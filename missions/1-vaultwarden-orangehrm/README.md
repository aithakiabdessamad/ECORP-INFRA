# Mission 1 : Vaultwarden + OrangeHRM

- **Vaultwarden** (gestionnaire de mots de passe) et **OrangeHRM 5.7** (RH) déployés en stack Docker Swarm `ecorp` sur APP02 (10.2.0.21).
- Base OrangeHRM : MariaDB 10.11 (aujourd'hui sur DB01, voir mission 2).
- Accès : Vaultwarden https://10.2.0.21:8081, OrangeHRM http://10.2.0.21:8082 (ou via le load balancer LB01 10.2.0.30).
- Test : connexion admin OrangeHRM OK (3 déc. 2026).
- Durcissement : panneau `/admin` Vaultwarden désactivé, `SIGNUPS_ALLOWED=false`, port 3306 non exposé.

> À ajouter : `compose.yml` de la stack (récupéré sur APP02, sans secrets).
