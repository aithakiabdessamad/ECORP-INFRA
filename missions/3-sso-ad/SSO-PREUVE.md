# Mission 3 : Intégration des applications à l'AD et authentification centralisée (GRP2)

> Mis à jour le 4 déc. 2026 (~22:30 UTC) avec les résultats réels. Journal brut : APP02 `~/ecorp-tests/SSO-TESTS.log`.

## Objectif (RépartitionE.docx)
« Intégrer les applications à AD et mettre en place une authentification centralisée. »

## Architecture retenue
| Appli | Méthode | Détail |
|---|---|---|
| Vaultwarden 1.37.5 | SSO OpenID Connect | Vaultwarden → **Dex v2.45.1** (fournisseur OIDC) → AD `ecorp.local` en **LDAPS** |
| OrangeHRM 5.7 | LDAP direct | Module LDAP intégré d'OrangeHRM → AD `ecorp.local` en **LDAPS** |

- Annuaire : **AD02 `10.2.0.11`, LDAPS port 636**, domaine `ecorp.local`.
- Pourquoi LDAPS : l'AD exige la signature LDAP (bind simple en 389 refusé : « Strong Auth Required », code 8) et n'avait aucun certificat LDAPS. On a créé un certificat auto-signé sur AD02 (CN `GRP2-AD02.ecorp.local`, empreinte `30BE2A9B…7278`, nom « LDAPS ECORP mission3 », valable jusqu'au 4 déc. 2028, magasins LocalMachine\My et Root) puis `renewServerCertificate`. La politique de Thomas n'a pas été affaiblie. Retour arrière : supprimer ce certificat.
- Compte de service en lecture seule : `svc-ldap` (conteneur Users, aucun droit d'admin).
- Compte de test : `test.sso` (conteneur Users).
- Aucun mot de passe n'est écrit dans un fichier : celui de `svc-ldap` est demandé à chaque déploiement (`read -s`) ; le secret client OIDC est aléatoire (`openssl rand`) dans `~/sso/vw-sso-secret` (droits 600).

## Ce qui a été mis en place (APP02, stack Swarm `ecorp`)
1. `~/sso/setup.sh` : certificat HTTPS auto-signé pour Vaultwarden (SAN IP 10.2.0.21), secret client OIDC, sauvegarde `compose.yml.bak-2026-12-04-sso`, image Dex.
2. `~/sso/sso.yml` : surcouche du stack (Vaultwarden en HTTPS + variables SSO, service `dex`, contrainte `node.hostname == grp2-app02` pour les 4 services).
3. `~/sso/dex.yml` : configuration Dex (connecteur LDAP vers `10.2.0.11:636`, login = `sAMAccountName`, e-mail = `userPrincipalName`, client `vaultwarden`).
4. `~/sso/deploy.sh` : seul moyen de redéployer le stack (`docker stack deploy -c compose.yml -c sso/sso.yml ecorp`).
5. `~/sso/finish.sh` + `~/sso/pwcheck.sh` : vérifient chaque mot de passe dès sa saisie (OK / FAUX), redéploient, configurent le LDAP d'OrangeHRM par son API (`PUT /api/v2/admin/ldap-config`), lancent la synchro et les tests.
6. `~/sso/hrmtest.sh` : synchro LDAP OrangeHRM + test de connexion de `test.sso` (bon et mauvais mot de passe).

URLs :
- Vaultwarden : https://10.2.0.21:8081 (bouton « Utiliser l'authentification unique »)
- Dex : http://10.2.0.21:5556/dex
- OrangeHRM : http://10.2.0.21:8082

## Vérifications faites (4 déc., ~19:12 UTC)
- `docker service ls` : ecorp_dex 1/1, ecorp_vaultwarden 1/1, ecorp_orangehrm 1/1, ecorp_orangehrm-db 1/1.
- Découverte OIDC : `curl http://10.2.0.21:5556/dex/.well-known/openid-configuration` → issuer `http://10.2.0.21:5556/dex`.
- Vaultwarden en HTTPS : `curl -k https://10.2.0.21:8081/alive` → 200 (log : « Rocket has launched from https://0.0.0.0:80 »).
- Chaîne SSO : `GET /identity/connect/authorize` sur Vaultwarden → **307** vers `http://10.2.0.21:5556/dex/auth?...client_id=vaultwarden...redirect_uri=https://10.2.0.21:8081/identity/connect/oidc-signin`.
- En suivant la redirection (`curl -L`), on arrive sur le formulaire Dex « Identifiant AD » / « Password » : la chaîne Vaultwarden → Dex marche jusqu'à la saisie AD.
- OrangeHRM toujours joignable (HTTP 302 vers la page de login).

## Tests de connexion réelle (4 déc. 2026)
| Test | Attendu | Résultat |
|---|---|---|
| Bind LDAPS `svc-ldap` vers AD02:636 | OK | **PASS** (22:05 UTC) |
| Vaultwarden : SSO avec `test.sso` + mot de passe AD | Page Dex → retour Vaultwarden avec un code | **PASS** (22:11 UTC, retour sur `/sso-connector.html?code=…`) |
| Vaultwarden : SSO avec un mauvais mot de passe AD | Refus par Dex | **PASS** (« Invalid Identifiant AD and password. ») |
| OrangeHRM : config LDAP (API) | HTTP 200 | **PASS** |
| OrangeHRM : synchro LDAP | `test.sso` créé dans OrangeHRM | **PASS** (22:22 UTC, `[OK] Success`, utilisateur id 2 « Test SSO », rôle ESS, e-mail `test.sso@ecorp.local`) |
| OrangeHRM : login `test.sso` + mot de passe AD | Connexion OK | **PASS** (22:22 UTC, redirigé vers `/dashboard/index`) |
| OrangeHRM : login `test.sso` + mauvais mot de passe | Refus | **PASS** (refusé) |
| OrangeHRM : compte `admin` local | Toujours OK (secours) | **PASS** (login admin OK dans finish.sh) |

### Problèmes rencontrés et corrections
- **Signature LDAP obligatoire** sur l'AD → passage en LDAPS sur AD02 (voir plus haut).
- **Synchro OrangeHRM en échec** (« Please check the settings for your LDAP configuration »). Vraie cause dans `src/log/ldap.log` : `Illegal mix of collations (utf8mb3 / utf8mb4)`. L'attribut d'identifiant unique `objectGUID` est binaire et casse la requête SQL d'OrangeHRM. Correction : identifiant unique = `sAMAccountName`. Synchro OK ensuite.
- Clavier de la console APP02 (AZERTY/QWERTY, Verr. Maj) : les premiers essais de mot de passe étaient faux ; `pwcheck.sh` vérifie maintenant chaque mot de passe dès sa saisie.

## Limites (honnêtes)
- Vaultwarden garde un **mot de passe maître** en plus du SSO : c'est voulu (coffre chiffré « zero-knowledge », la clé ne peut pas venir de l'AD).
- LDAPS uniquement sur **AD02** (AD01 n'a pas de certificat) : si AD02 tombe, plus d'authentification AD. Amélioration : certificat LDAPS sur AD01 aussi (idéalement signé par une AC d'entreprise) et 2e hôte dans Dex/OrangeHRM.
- Certificat LDAPS auto-signé : Dex (`insecureSkipVerify`) et OrangeHRM (`LDAPTLS_REQCERT=never`) ne vérifient pas le certificat. Chiffré, mais pas authentifié.
- OrangeHRM enregistre le mot de passe de `svc-ldap` en clair dans sa base (`hs_hr_config`, clé `ldap_settings`) : limite du logiciel. Le compte n'a que des droits de lecture.
- Le mot de passe de `svc-ldap` est passé à Dex en variable d'environnement : visible par un admin Docker (`docker service inspect`). Amélioration : secret Docker.
- Le filtre LDAP d'OrangeHRM ne synchronise que `test.sso` pour l'instant (à élargir à un groupe AD quand Thomas aura fini l'import des utilisateurs).
- Certificat HTTPS de Vaultwarden auto-signé (avertissement navigateur) ; une PKI interne (celle de Thomas pour le VPN) pourrait le signer.
- Dex garde ses sessions en mémoire : après un redémarrage de Dex, il faut se reconnecter.
- Après un redéploiement, il faut retaper le mot de passe de `svc-ldap` (choix de sécurité).

## Nettoyage (4 déc. 2026, 22:32 UTC)
- Inscriptions libres de Vaultwarden coupées : `SIGNUPS_ALLOWED=false` (dans `~/compose.yml`, sauvegarde `compose.yml.bak-2026-12-04-signups`, et appliqué au service par `docker service update --env-add`, sans redéployer Dex).
- Service de test Swarm `hatest` supprimé (`docker service rm hatest`).
- Vérifications (`~/sso/checkclean.sh`, journal `SSO-TESTS.log`) : 4 services 1/1, `SIGNUPS_ALLOWED=false` dans le conteneur, Vaultwarden `/alive` 200, inscription d'un inconnu refusée (« Registration not allowed or user already exists »), redirection SSO Vaultwarden → page de connexion Dex « Identifiant AD » OK.
- Note : d'après la doc SSO de Vaultwarden, la création de compte au premier login SSO dépend de `SIGNUPS_DOMAINS_WHITELIST` (vide ici), pas de `SIGNUPS_ALLOWED`. La création complète d'un nouveau coffre par SSO (mot de passe maître) n'a pas été testée dans un navigateur.

## Retour arrière
`docker stack deploy -c ~/compose.yml.bak-2026-12-04-sso ecorp` puis `docker service rm ecorp_dex` (aucune donnée supprimée ; Vaultwarden revient en HTTP).
