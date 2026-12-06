# Mission 4 : Résilience des bases, sauvegardes et restauration

Scripts et explications : [scripts/backup/](../../scripts/backup/).

- Sauvegarde quotidienne à 02:00 UTC (cron), copie vers APP01 à 02:30 UTC.
- Base OrangeHRM sauvegardée depuis DB01 (10.2.0.40), base Vaultwarden (SQLite) depuis APP02.
- Restauration testée dans un conteneur isolé : 168/168 tables, intégrité Vaultwarden OK, temps de restauration ~30 s.
