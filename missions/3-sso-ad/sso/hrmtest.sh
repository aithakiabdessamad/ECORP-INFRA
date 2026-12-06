#!/bin/bash
# Test OrangeHRM : test.sso se connecte avec son mot de passe AD (LDAPS AD02)
LOG=/home/admin-ecorp/ecorp-tests/SSO-TESTS.log
HRM=http://10.2.0.21:8082/web/index.php
T=$(mktemp -d); chmod 700 "$T"
log(){ echo "$*" | tee -a "$LOG"; }
source /home/admin-ecorp/sso/pwcheck.sh
hl(){ local tok
  tok=$(curl -s -c "$3" -b "$3" "$HRM/auth/login" | grep -o 'token="&quot;[^&]*' | head -1 | sed 's/.*&quot;//')
  curl -s -o /dev/null -w '%{redirect_url}' -c "$3" -b "$3" --data-urlencode "_token=$tok" --data-urlencode "username=$1" --data-urlencode "password=$2" "$HRM/auth/validate"; }
log "===== Test OrangeHRM LDAP : $(date -u '+%F %T') UTC ====="
log "[3] Synchro LDAP (uniqueId=sAMAccountName) : $(docker exec $(docker ps -q -f name=ecorp_orangehrm.1) php bin/console orangehrm:ldap-sync-user 2>&1 | grep -o 'OK.*\|ERROR.*')"
P=$(readpw "Mot de passe AD de test.sso : ")
R=$(hl test.sso "$P" "$T/a")
case "$R" in *auth/login*|"") log "[3] ECHEC : test.sso refuse par OrangeHRM ($R)";; *) log "[3] OK : test.sso connecte a OrangeHRM avec son mot de passe AD (-> $R)";; esac
R=$(hl test.sso "mauvais-mot-de-passe" "$T/b")
case "$R" in *auth/login*) log "[3] OK : mauvais mot de passe refuse par OrangeHRM";; *) log "[3] ATTENTION ($R)";; esac
rm -rf "$T"; unset P
