#!/bin/bash
# ECORP GRP2 - APP02 : test de restauration ISOLE (conteneurs jetables, --network none)
# Ne touche ni aux services ni aux volumes de production.
# Usage : sudo bash ecorp-restore-test.sh /home/admin-ecorp/backups/ecorp-AAAAMMJJ-HHMMSS
set -euo pipefail
D=${1:?usage: $0 dossier_de_sauvegarde}
cd "$D"
echo "== 1. Sommes SHA-256"; sha256sum -c SHA256SUMS

echo "== 2. OrangeHRM : restauration dans un MariaDB jetable"
N=ecorp-restoretest-db
P=$(openssl rand -hex 16)          # mot de passe jetable, jamais affiche
T0=$(date +%s)
docker run -d --rm --name $N --network none -e MARIADB_ROOT_PASSWORD="$P" mariadb:10.11 > /dev/null
trap 'docker rm -f $N ecorp-restoretest-vw > /dev/null 2>&1 || true' EXIT
for i in $(seq 60); do docker exec -e MYSQL_PWD="$P" $N mariadb -uroot -e 'select 1' > /dev/null 2>&1 && break; sleep 2; done
gunzip -c orangehrm.sql.gz | docker exec -i -e MYSQL_PWD="$P" $N mariadb -uroot
R=$(docker exec -e MYSQL_PWD="$P" $N mariadb -uroot -N -e "select count(*) from information_schema.tables where table_schema=database()" orangehrm)
U=$(docker exec -e MYSQL_PWD="$P" $N mariadb -uroot -N -e "select count(*) from ohrm_user" orangehrm)
echo "tables prod=$(cat orangehrm.tables.prod) restaurees=$R ; comptes ohrm_user=$U"
echo "rto_db_s=$(( $(date +%s) - T0 ))"
docker rm -f $N > /dev/null

echo "== 3. Vaultwarden : integrite + demarrage d'un Vaultwarden jetable"
T=$(mktemp -d /tmp/vw-restoretest.XXXX)
cp vaultwarden-db.sqlite3 "$T/db.sqlite3"
tar xzf vaultwarden-files.tgz -C "$T"
T1=$(date +%s)
docker run --rm --network none -v "$T":/d orangehrm/orangehrm:5.7 php -r '$d=new SQLite3("/d/db.sqlite3");echo "integrity_check=",$d->querySingle("pragma integrity_check"),"\n";foreach(["users","ciphers","organizations"] as $t)echo $t,"=",$d->querySingle("select count(*) from $t"),"\n";'
docker run -d --rm --name ecorp-restoretest-vw --network none -v "$T":/data vaultwarden/server:latest > /dev/null
ok=0; for i in $(seq 30); do docker logs ecorp-restoretest-vw 2>&1 | grep -q 'Rocket has launched' && { ok=1; break; }; sleep 2; done
echo "vaultwarden_demarre=$ok ; rto_vw_s=$(( $(date +%s) - T1 ))"
docker rm -f ecorp-restoretest-vw > /dev/null
rm -rf "$T"
echo "== Fin : conteneurs jetables supprimes"
