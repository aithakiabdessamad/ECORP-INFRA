# Mission 2 : Haute disponibilité (Docker Swarm + load balancer)

État final au 5 déc. 2026 :

| VM | IP | Rôle |
|---|---|---|
| APP02 | 10.2.0.21 | Manager Swarm (leader), applis |
| APP01 | 10.2.0.20 | Manager Swarm, applis |
| LB01 | 10.2.0.30 | HAProxy : Vaultwarden 8081, OrangeHRM 8082, Dex 5556 |
| DB01 | 10.2.0.40 | Manager Swarm, MariaDB 10.11 (base OrangeHRM) |

- 3 managers Swarm : le cluster garde le quorum si un nœud tombe.
- OrangeHRM tourne en 2 répliques (APP01 + APP02) derrière HAProxy, base unique sur DB01.

## Tests de panne (PASS)
| Panne simulée | Résultat |
|---|---|
| Arrêt d'APP01 | Bascule en ~1 s via HAProxy |
| Arrêt d'APP02 | OrangeHRM : 0 erreur côté client |
| Arrêt de DB01 | Service revenu en ~70 s |

Historique : premier test Swarm du 4 déc. dans [SWARM-HA-4dec.md](SWARM-HA-4dec.md).

> À ajouter : `haproxy.cfg` (LB01) et les journaux de test (`/root/mission2-tests/` sur LB01).
