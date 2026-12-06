# Mission 4 – Sauvegarde et test de restauration (APP02, GRP2)

Cible : APP02 (10.2.0.21), stack Swarm `ecorp`.

| Donnée | Méthode | Fichier |
|---|---|---|
| Base OrangeHRM (`orangehrm`, MariaDB 10.11) | `mariadb-dump --single-transaction` (à chaud, sans verrou bloquant) | `orangehrm.sql.gz` |
| Base Vaultwarden (SQLite) | API `backup` de SQLite depuis un conteneur jetable, volume monté en lecture seule | `vaultwarden-db.sqlite3` |
| Autres fichiers Vaultwarden (clé RSA, pièces jointes…) | `tar` du volume, hors `db.sqlite3*` | `vaultwarden-files.tgz` |
| Intégrité | `sha256sum` | `SHA256SUMS` |

Dossier : `/home/admin-ecorp/backups/ecorp-AAAAMMJJ-HHMMSS` (droits 700, root).

## Utilisation

```bash
sudo bash ~/ecorp-scripts/ecorp-backup.sh
sudo bash ~/ecorp-scripts/ecorp-restore-test.sh /home/admin-ecorp/backups/ecorp-AAAAMMJJ-HHMMSS
```

Le test de restauration n'utilise que des conteneurs jetables en `--network none`
(MariaDB et Vaultwarden), puis les supprime. La production n'est jamais modifiée.

## Résultat du test du 03/12/2026 (sauvegarde `ecorp-20261203-153949`)

- SHA-256 : 3/3 OK.
- OrangeHRM : 168 tables en production, 168 tables restaurées ; 1 compte (`ohrm_user`). Restauration en 25 s.
- Vaultwarden : `integrity_check = ok` ; un Vaultwarden jetable démarre sur la copie en 5 s.
  À noter : 0 utilisateur et 0 élément dans le coffre au moment de la sauvegarde.
- Durée de la sauvegarde : 11 s. Taille : environ 0,5 Mo.
- Après le test : services `ecorp_*` toujours 1/1, conteneurs de production inchangés (Up 41 h), aucun conteneur de test restant.

## RPO / RTO (observations)

- RPO actuel : celui du dernier lancement manuel (pas encore d'automatisation). Avec une exécution quotidienne, RPO = 24 h.
- RTO mesuré pour les données seules : environ 30 s (25 s base OrangeHRM + 5 s Vaultwarden), hors temps de décision et de remise en service.
- Limite : les sauvegardes sont sur APP02 lui-même. Si la VM est perdue, elles le sont aussi. Il faut une copie hors machine.

## Pistes (non mises en place)

- cron quotidien (ex. 02h00) + rétention 7 jours.
- Copie hors machine (autre VM GRP2 ou stockage Proxmox) avec vérification des SHA-256 à l'arrivée.
- Test de restauration automatique hebdomadaire avec `ecorp-restore-test.sh`.
