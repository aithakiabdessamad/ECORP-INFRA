# ECORP GRP2 - Mission 7 : tests de panne et de sécurité (APP02, 03/12/2026)

Scripts et journaux : ~/ecorp-tests/ (t.sh, resultats-2026-12-03-1614.log, retest.log)

| # | Test | Attendu | Observé | Résultat |
|---|------|---------|---------|----------|
| 1 | docker kill Vaultwarden | Swarm recrée le conteneur, HTTP 200, données intactes | Recréé, HTTP 200 après 66 s, /data intact (db.sqlite3, rsa_key.pem) | PASS |
| 2 | docker kill MariaDB (OrangeHRM) | Recréée, données conservées | Recréée en 7 s, 168 tables + user admin présents, login HRM HTTP 200 | PASS |
| 3a | docker kill OrangeHRM (16:15) | Recréé, page login HTTP 200 | Recréé mais HTTP 500 : lib/confs (Conf.php, cryptokeys) n'était pas sur un volume | FAIL |
| 3b | Correction puis nouveau kill OrangeHRM (16:35) | Recréé, HTTP 200, config conservée | Volume ecorp_hrm_confs monté sur /var/www/html/lib/confs (compose.yml mis à jour). Recréé, HTTP 200 en 7 s, Conf.php présent | PASS |
| 4 | Port MariaDB exposé ? | Aucun port publié | Ports publiés : null ; 0 socket 3306 sur l'hôte | PASS |
| 5 | MariaDB mauvais mot de passe | Accès refusé | ERROR 1045 Access denied | PASS |
| 6 | Vaultwarden /admin | Panneau admin inaccessible | « admin panel is disabled », pas d'ADMIN_TOKEN | PASS |

Sauvegardes : restauration isolée déjà testée (mission 4, 168/168 tables).

Point d'attention : Vaultwarden SIGNUPS_ALLOWED=true (création de compte ouverte) ; à passer à false une fois les comptes créés.

Mise à jour 4 déc. 2026 : `SIGNUPS_ALLOWED=false` appliqué sur Vaultwarden.
