# OrangeHRM : valeurs à saisir pour le LDAP (Admin > Configuration > LDAP Configuration)

Se connecter à http://10.2.0.21:8082 avec `admin`, puis :

| Champ | Valeur |
|---|---|
| Enable | activé |
| Host | 10.2.0.10 |
| Port | 389 |
| Encryption | None |
| LDAP Implementation | Active Directory |
| Bind Anonymously | désactivé |
| Distinguished Name | svc-ldap@ecorp.local |
| Password | (mot de passe de svc-ldap, tapé par ABDE) |
| Base Distinguished Name | DC=ecorp,DC=local |
| Search Scope | Subtree |
| User Name Attribute | sAMAccountName |
| User Search Filter | (&(objectCategory=person)(objectClass=user)(sAMAccountName=test.sso)) |
| User Unique ID Attribute | objectGUID |
| First Name / Last Name | givenName / sn |
| Work Email | userPrincipalName |
| Sync Interval | 1 heure |

Puis « Test Connection » (doit afficher OK), « Save », et « Sync Now ».

Note : le filtre ne prend que `test.sso` pour le test. Une fois les 250 utilisateurs de Thomas importés, enlever `(sAMAccountName=test.sso)` pour synchroniser tout le monde.
