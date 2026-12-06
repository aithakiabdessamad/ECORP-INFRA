# Mission 6 : IDS/IPS et règles pare-feu (OPNsense)

Rapport complet avec tous les tests : [IDS-PREUVE.md](../../preuves/mission6/IDS-PREUVE.md). Captures : [preuves/mission6/](../../preuves/mission6/).

- Suricata sur le LAN en **IPS** (Netmap) : règles `attack_response` en Drop. Test `uid=0(root)` bloqué.
- Règles LAN : blocage + log de SMB/FTP/Telnet et DNS sortants (seuls AD01/AD02 sortent en DNS).
- Interface d'admin OPNsense limitée à AD01/AD02.
- Alertes envoyées au SIEM (mission 5).
