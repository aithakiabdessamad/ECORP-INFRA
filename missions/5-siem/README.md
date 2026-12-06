# Mission 5 : Centralisation des logs (Syslog / SIEM)

Collecteur **rsyslog sur APP02** (10.2.0.21, UDP 514), un fichier par source dans `/var/log/remote/` :

| Source | Fichier | Envoi |
|---|---|---|
| AD01 (journaux Windows Security + System) | `AD01.log` | tâche planifiée PowerShell toutes les 5 min |
| OPNsense (pare-feu, Suricata IDS/IPS, OpenVPN) | `OPNsense.internal.log` | Remote logging OPNsense |
| APP01 | `grp2-app01.log` | rsyslog |
| APP02 | `grp2-app02.log` | local |

Preuve logs VPN : [siem-logs-vpn.png](../../preuves/siem-logs-vpn.png) (1073 lignes OpenVPN reçues le 5 déc.).

## Limites
- Collecteur sur APP02, pas sur une VM dédiée (choix assumé, manque de RAM).
- Logs des conteneurs Docker non centralisés.

> À ajouter : config rsyslog d'APP02, `SIEM.md`, script PowerShell d'AD01.
