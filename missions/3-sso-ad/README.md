# Mission 3 : Applications intégrées à l'AD (SSO)

- Vaultwarden : SSO OpenID Connect via **Dex** -> AD en LDAPS (AD02, port 636).
- OrangeHRM : LDAP intégré -> AD, filtre sur les 10 groupes `GG_*` (251 comptes synchronisés).

Rapport et tests : [SSO-PREUVE.md](SSO-PREUVE.md). Fichiers de déploiement : [sso/](sso/).
Aucun secret dans ces fichiers : le mot de passe de `svc-ldap` est demandé au déploiement, le secret OIDC est généré sur la VM.
