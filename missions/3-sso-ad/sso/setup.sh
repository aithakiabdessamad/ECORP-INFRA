#!/bin/bash
# Preparation unique du SSO (mission 3) sur APP02, sans sudo. Ne supprime rien.
set -e
cd /home/admin-ecorp/sso
# 1. Certificat HTTPS auto-signe pour Vaultwarden
if [ ! -f ssl/cert.pem ]; then
  mkdir -p ssl; chmod 700 ssl
  openssl req -x509 -newkey rsa:2048 -nodes -days 825 \
    -subj "/CN=10.2.0.21/O=ECORP" -addext "subjectAltName=IP:10.2.0.21" \
    -keyout ssl/key.pem -out ssl/cert.pem
fi
# copie dans le volume vw_data (dossier ssl) via un conteneur jetable
docker run --rm --entrypoint sh -v ecorp_vw_data:/data -v /home/admin-ecorp/sso/ssl:/src:ro \
  vaultwarden/server:latest -c 'mkdir -p /data/ssl && cp /src/cert.pem /src/key.pem /data/ssl/ && ls -l /data/ssl'
# 2. Secret client OIDC Vaultwarden <-> Dex (aleatoire, lisible par admin-ecorp seulement)
if [ ! -f vw-sso-secret ]; then
  (umask 077; openssl rand -hex 24 > vw-sso-secret)
fi
# 3. Sauvegarde de compose.yml avant redeploiement
cp -n ../compose.yml ../compose.yml.bak-2026-12-04-sso
# 4. Image Dex
docker pull dexidp/dex:v2.45.1
echo "OK : setup termine. Lancer ensuite : bash ~/sso/deploy.sh"
