#!/bin/bash
# ECORP GRP2 - APP02 : sauvegarde coherente OrangeHRM (MariaDB) + Vaultwarden (SQLite)
# Lecture seule sur la production : aucun service n'est arrete ni modifie.
# Usage : sudo bash ecorp-backup.sh   -> affiche le dossier cree
set -euo pipefail
umask 077
BASE=${BACKUP_BASE:-/home/admin-ecorp/backups}
D=$BASE/ecorp-$(date +%Y%m%d-%H%M%S)
mkdir -p "$D"; cd "$D"
T0=$(date +%s)

# 1) OrangeHRM : dump transactionnel (InnoDB, sans verrou bloquant)
DB=$(docker ps -qf name=ecorp_orangehrm-db.1)
[ -n "$DB" ] || { echo "conteneur ecorp_orangehrm-db introuvable"; exit 1; }
docker exec "$DB" sh -c 'MYSQL_PWD="$MARIADB_ROOT_PASSWORD" exec mariadb-dump -uroot --single-transaction --quick --routines --triggers --events --databases orangehrm' > orangehrm.sql
tail -1 orangehrm.sql | grep -q 'Dump completed' || { echo "dump incomplet"; exit 1; }
docker exec "$DB" sh -c 'MYSQL_PWD="$MARIADB_ROOT_PASSWORD" mariadb -uroot -N -e "select count(*) from information_schema.tables where table_schema=database()" orangehrm' > orangehrm.tables.prod
gzip -9 orangehrm.sql

# 2) Vaultwarden : copie a chaud via l'API backup de SQLite (volume monte en lecture seule)
IMG=orangehrm/orangehrm:5.7   # image locale qui contient PHP + SQLite3
docker run --rm --network none -v ecorp_vw_data:/data:ro -v "$D":/out "$IMG" \
  php -r '$s=new SQLite3("/data/db.sqlite3",SQLITE3_OPEN_READONLY);$d=new SQLite3("/out/vaultwarden-db.sqlite3");if(!$s->backup($d))exit(1);'
# autres fichiers (cle RSA, pieces jointes, sends...) hors base
tar czf vaultwarden-files.tgz -C /var/lib/docker/volumes/ecorp_vw_data/_data --exclude='./db.sqlite3*' .

sha256sum orangehrm.sql.gz vaultwarden-db.sqlite3 vaultwarden-files.tgz > SHA256SUMS
echo "backup_duree_s=$(( $(date +%s) - T0 ))" | tee duree.txt
ls -la "$D"
echo "$D"
