#!/bin/bash
# Mission 3 - fin : redeploiement avec le vrai compte svc-ldap, LDAP d'OrangeHRM, tests reels.
# Demande 3 mots de passe (jamais affiches ni stockes). Resultats : ~/ecorp-tests/SSO-TESTS.log
cd /home/admin-ecorp
mkdir -p ecorp-tests
LOG=/home/admin-ecorp/ecorp-tests/SSO-TESTS.log
HRM=http://10.2.0.21:8082/web/index.php
VW=https://10.2.0.21:8081
T=$(mktemp -d); chmod 700 "$T"
log(){ echo "$*" | tee -a "$LOG"; }
readpw(){ local raw; read -rsp "$1" raw; echo >&2; printf "%s" "$raw"; }
source /home/admin-ecorp/sso/pwcheck.sh
log "===== Tests SSO mission 3 : $(date -u '+%F %T') UTC ====="

LDAP_BIND_PW=$(readpw "1/3 Mot de passe AD de svc-ldap : ")
HRM_ADMIN_PW=$(readpw "2/3 Mot de passe OrangeHRM du compte admin : ")
TEST_PW=$(readpw "3/3 Mot de passe AD de test.sso : ")
export LDAP_BIND_PW HRM_ADMIN_PW TEST_PW

# --- 1. Redeploiement (Dex avec le vrai compte de service) ---
export VW_SSO_SECRET="$(cat sso/vw-sso-secret)"
docker stack deploy -c compose.yml -c sso/sso.yml ecorp >/dev/null 2>&1 && log "[1] Stack redeploye (Dex + Vaultwarden SSO)" || log "[1] ECHEC redeploiement"
docker service update --force -q ecorp_dex >/dev/null 2>&1
log "[1] Attente que OrangeHRM et Dex soient prets..."
for i in $(seq 1 60); do [ "$(curl -s -o /dev/null -w '%{http_code}' "$HRM/auth/login")" = 200 ] && curl -sf -o /dev/null http://10.2.0.21:5556/dex/.well-known/openid-configuration && break; sleep 3; done
sleep 5

# --- 2. OrangeHRM : config LDAP via l'API, test de connexion, synchro ---
hrm_login(){ # $1=user $2=pass $3=cookiejar -> affiche la redirection finale
  local tok
  tok=$(curl -s -c "$3" -b "$3" "$HRM/auth/login" | grep -o 'token="&quot;[^&]*' | head -1 | sed 's/.*&quot;//')
  curl -s -o /dev/null -w '%{redirect_url}' -c "$3" -b "$3" \
    --data-urlencode "_token=$tok" --data-urlencode "username=$1" --data-urlencode "password=$2" "$HRM/auth/validate"
}
R=$(hrm_login admin "$HRM_ADMIN_PW" "$T/admin")
case "$R" in *auth/login*|"") log "[2] ECHEC login admin OrangeHRM ($R)";; *) log "[2] Login admin OrangeHRM OK";; esac
python3 - > "$T/ldap.json" <<'PY'
import json, os
print(json.dumps({
 "enable": True, "hostname": "10.2.0.11", "port": 636, "encryption": "ssl",
 "ldapImplementation": "ActiveDirectory", "bindAnonymously": False,
 "bindUserDN": "svc-ldap@ecorp.local", "bindUserPassword": os.environ["LDAP_BIND_PW"],
 "userLookupSettings": [{"baseDN": "DC=ecorp,DC=local", "searchScope": "sub",
   "userNameAttribute": "sAMAccountName", "userUniqueIdAttribute": "sAMAccountName",
   "userSearchFilter": "(&(objectCategory=person)(objectClass=user)(sAMAccountName=test.sso))",
   "employeeSelectorMapping": []}],
 "dataMapping": {"firstName": "givenName", "lastName": "sn", "workEmail": "userPrincipalName"},
 "mergeLDAPUsersWithExistingSystemUsers": False, "syncInterval": 1}))
PY
api(){ curl -s -b "$T/admin" -H 'Content-Type: application/json' "$@"; }
C=$(api -o "$T/put.out" -w '%{http_code}' -X PUT --data-binary @"$T/ldap.json" "$HRM/api/v2/admin/ldap-config")
log "[2] Config LDAP OrangeHRM enregistree : HTTP $C"
api -X POST --data-binary @"$T/ldap.json" "$HRM/api/v2/admin/ldap-test-connection" | sed 's/"bindUserPassword":"[^"]*"//' | cut -c1-400 | tee -a "$LOG"; echo | tee -a "$LOG"
api -X POST -d '{}' "$HRM/api/v2/admin/ldap/user-sync" | cut -c1-300 | tee -a "$LOG"; echo | tee -a "$LOG"
sleep 5
api "$HRM/api/v2/admin/users?limit=50" | grep -o '"userName":"[^"]*"' | tr '\n' ' ' | tee -a "$LOG"; echo | tee -a "$LOG"
rm -f "$T/ldap.json"

# --- 3. Test OrangeHRM : connexion de test.sso avec son mot de passe AD ---
R=$(hrm_login test.sso "$TEST_PW" "$T/test")
case "$R" in *auth/login*|"") log "[3] ECHEC : test.sso ne peut pas se connecter a OrangeHRM ($R)";; *) log "[3] OK : test.sso connecte a OrangeHRM avec son mot de passe AD (-> $R)";; esac
R=$(hrm_login test.sso "mauvais-mot-de-passe" "$T/bad")
case "$R" in *auth/login*) log "[3] OK : mauvais mot de passe refuse par OrangeHRM";; *) log "[3] ATTENTION : mauvais mot de passe accepte ? ($R)";; esac

# --- 4. Test Vaultwarden : SSO via Dex -> AD ---
log "[4] Attente de Dex..."
for i in $(seq 1 30); do curl -s -o /dev/null http://10.2.0.21:5556/dex/.well-known/openid-configuration && break; sleep 3; done
sso_try(){ # $1=user $2=pass $3=jar -> URL finale
  local AUTH="$VW/identity/connect/authorize?client_id=web&redirect_uri=$VW/sso-connector.html&response_type=code&scope=api%20offline_access&state=m3test$RANDOM$RANDOM&code_challenge=abcdefghijklmnopqrstuvwxyzabcdefghijklmnopq&code_challenge_method=S256&domain_hint=ecorp"
  local LOGIN
  LOGIN=$(curl -sk -L -c "$3" -b "$3" -o /dev/null -w '%{url_effective}' "$AUTH")
  curl -sk -L -c "$3" -b "$3" -o "$3.html" -w '%{url_effective}' --max-redirs 10 \
    --data-urlencode "login=$1" --data-urlencode "password=$2" "$LOGIN"
}
R=$(sso_try test.sso "$TEST_PW" "$T/vw")
case "$R" in *sso-connector.html*code=*) log "[4] OK : SSO Vaultwarden -> Dex -> AD reussi pour test.sso (retour sur ${R%%\?*} avec un code)";; *) log "[4] ECHEC SSO Vaultwarden (URL finale : ${R%%\?*})"; grep -o 'Invalid[^<]*' "$T/vw.html" | head -1 | tee -a "$LOG";; esac
R=$(sso_try test.sso "mauvais-mot-de-passe" "$T/vwbad")
case "$R" in *sso-connector.html*) log "[4] ATTENTION : mauvais mot de passe accepte par Dex ?";; *) log "[4] OK : mauvais mot de passe refuse par Dex ($(grep -o 'Invalid[^<]*' "$T/vwbad.html" | head -1))";; esac

unset LDAP_BIND_PW HRM_ADMIN_PW TEST_PW
rm -rf "$T"
docker service ls --format '{{.Name}} {{.Replicas}}' | tee -a "$LOG"
log "===== Fin des tests ====="
