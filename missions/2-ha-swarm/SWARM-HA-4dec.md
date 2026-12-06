# Mission 2 : Haute dispo Docker Swarm (GRP2) : résultats du 4 déc. 2026

## Cluster
| Nœud | IP | Rôle |
|---|---|---|
| grp2-app02 | 10.2.0.21 | Manager (Leader) |
| grp2-app01 | 10.2.0.20 | Worker |

Pas de VM APP03 (2005) dans Proxmox. Avec 2 nœuds, un seul manager : si APP02 tombe, les services continuent de tourner mais on ne peut plus les gérer tant qu'APP02 n'est pas revenu (limite documentée).

## Ce qui a été corrigé
- Le Swarm annonçait 10.2.0.20 (l'IP d'APP01). `force-new-cluster` ne changeait rien, donc le Swarm a été recréé (`leave --force`, puis `init --advertise-addr 10.2.0.21`), avec l'accord d'ABDE.
- `compose.yml` (APP02, /home/admin-ecorp) n'était pas à jour : il manquait le volume `hrm_confs:/var/www/html/lib/confs` d'OrangeHRM et la section volumes était cassée. Corrigé et validé (`docker stack config`). Sauvegarde : `compose.yml.bak-2026-12-04`.
- Stack `ecorp` redéployée : 3 services en 1/1, volumes gardés. Vaultwarden : HTTP 200. OrangeHRM : 302 vers la page de login (pas l'installateur, donc la config est conservée).
- APP01 rattaché en worker (les conteneurs Nextcloud/Dolibarr de Thomas ne sont pas touchés : ce sont des conteneurs compose hors Swarm).

## Test HA
Service de test `hatest` (image traefik/whoami, 4 répliques, port 8090).
1. Au départ : 2 répliques sur APP01, 2 sur APP02.
2. 17:36:13 UTC : APP01 passé en `drain` (on simule sa perte).
3. 17:36:24 UTC : les 2 répliques d'APP01 sont recréées sur APP02 environ 5 s plus tard, et le service reste en **4/4**. `curl` sur le port 8090 répond.
4. APP01 remis en `active`, répliques rééquilibrées 2/2.

Résultat : **PASS**. Preuve brute sur APP02 : `~/ecorp-tests/swarm-preuve.log`.

## Limites
- Un seul manager (il en faudrait 3 pour un vrai quorum).
- Les apps de la stack ecorp utilisent des volumes locaux (pas de stockage partagé). Pour qu'elles ne partent jamais sur APP01 (où leurs données n'existent pas), une contrainte `node.hostname==grp2-app02` a été ajoutée aux 3 services (`docker service update --constraint-add`). Vérifié à 17:41 UTC : les 3 tâches tournent sur grp2-app02, Vaultwarden répond 200 et OrangeHRM 302.
- Cette contrainte est sur les services en place, pas encore dans `compose.yml` : en cas de nouveau `stack deploy`, il faut l'ajouter (bloc `deploy: placement: constraints`) ou refaire le `service update`.
- Le service de test `hatest` (port 8090) tourne encore ; il peut être supprimé avec `docker service rm hatest`.
