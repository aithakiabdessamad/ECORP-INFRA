#!/bin/bash
# Verifs apres nettoyage : inscriptions libres coupees, hatest supprime, Vaultwarden + SSO OK
LOG=/home/admin-ecorp/ecorp-tests/SSO-TESTS.log
VW=https://10.2.0.21:8081
log(){ echo "$*" | tee -a "$LOG"; }
log "===== Nettoyage (SIGNUPS_ALLOWED=false, hatest supprime) : $(date -u '+%F %T') UTC ====="
log "[5] Services : $(docker service ls --format '{{.Name}} {{.Replicas}}' | tr '\n' ' ')"
log "[5] Env Vaultwarden : $(docker exec $(docker ps -q -f name=ecorp_vaultwarden.1) env | grep '^SIGNUPS_ALLOWED')"
log "[5] Vaultwarden /alive : HTTP $(curl -sk -o /dev/null -w '%{http_code}' $VW/alive)"
R=$(curl -sk -H 'Content-Type: application/json' -d '{"email":"intrus@exemple.com","name":"intrus"}' $VW/identity/accounts/register/send-verification-email)
log "[5] Inscription libre (intrus@exemple.com) : $(echo "$R" | grep -o '"message":"[^"]*"' | head -1 || echo "$R" | head -c 200)"
AUTH="$VW/identity/connect/authorize?client_id=web&redirect_uri=$VW/sso-connector.html&response_type=code&scope=api%20offline_access&state=m3c$RANDOM&code_challenge=abcdefghijklmnopqrstuvwxyzabcdefghijklmnopq&code_challenge_method=S256&domain_hint=ecorp"
U=$(curl -sk -L -o /tmp/dexpage.html -w '%{url_effective}' "$AUTH")
log "[5] SSO Vaultwarden -> Dex : page finale ${U%%\?*} ($(grep -o 'Identifiant AD' /tmp/dexpage.html | head -1))"
rm -f /tmp/dexpage.html
