# ECORP-INFRA

Infrastructure informatique sécurisée pour l'entreprise fictive ECORP (projet ESILV, groupe 2), hébergée sur Proxmox.

## Architecture

Réseau LAN `10.2.0.0/24`, domaine `ecorp.local`, VPN `10.2.10.0/24`.

| VM | IP | Rôle |
|---|---|---|
| FW (OPNsense) | 10.2.0.1 | Pare-feu, IDS/IPS Suricata, OpenVPN + MFA |
| AD01 | 10.2.0.10 | Contrôleur de domaine, DNS |
| AD02 | 10.2.0.11 | Contrôleur de domaine, LDAPS |
| APP01 | 10.2.0.20 | Docker Swarm : Nextcloud, Dolibarr, OrangeHRM |
| APP02 | 10.2.0.21 | Docker Swarm (leader) : Vaultwarden, OrangeHRM, Dex, collecteur Syslog |
| LB01 | 10.2.0.30 | HAProxy (load balancer) |
| DB01 | 10.2.0.40 | MariaDB |

## Missions

| # | Mission | Dossier | État |
|---|---|---|---|
| 1 | Vaultwarden + OrangeHRM | [missions/1-vaultwarden-orangehrm](missions/1-vaultwarden-orangehrm/) | ✅ |
| 2 | Haute dispo (Swarm, HAProxy, DB dédiée) | [missions/2-ha-swarm](missions/2-ha-swarm/) | ✅ |
| 3 | SSO / intégration AD | [missions/3-sso-ad](missions/3-sso-ad/) | ✅ |
| 4 | Sauvegardes et restauration | [missions/4-sauvegardes](missions/4-sauvegardes/) | ✅ |
| 5 | Centralisation des logs (SIEM) | [missions/5-siem](missions/5-siem/) | ✅ |
| 6 | IDS/IPS + règles pare-feu | [missions/6-ids-ips](missions/6-ids-ips/) | ✅ |
| 7 | Tests de panne et de sécurité | [missions/7-tests](missions/7-tests/) | ✅ |
| 8 | Documentation | ce dépôt | 🔄 en cours |

Autres parties (AD, utilisateurs, VPN + MFA, Nextcloud, Dolibarr) : réalisées par Thomas.

## Sécurité du dépôt

Aucun mot de passe ni secret n'est publié : les scripts demandent les mots de passe à l'exécution ou les génèrent sur la VM. Voir `.gitignore`.

_Dernière mise à jour : 9 décembre 2026._
