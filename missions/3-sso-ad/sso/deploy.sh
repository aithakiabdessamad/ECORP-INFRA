#!/bin/bash
# Redeploie le stack ecorp AVEC le SSO. Demande le mot de passe du compte svc-ldap (jamais stocke).
set -e
cd /home/admin-ecorp
read -rsp "Mot de passe AD de svc-ldap : " LDAP_BIND_PW; echo
export LDAP_BIND_PW
export VW_SSO_SECRET="$(cat /home/admin-ecorp/sso/vw-sso-secret)"
docker stack config -c compose.yml -c sso/sso.yml > /dev/null
docker stack deploy -c compose.yml -c sso/sso.yml ecorp
echo "OK : stack ecorp redeploye avec Dex + SSO Vaultwarden"
