# Mission 6 : IDS/IPS + règles de pare-feu (GRP2 / ECORP)

Date : 4 décembre 2026, ~19:00 (heure de Paris). Fait par ABDE (avec Claude).

## 1. Ce qui a été mis en place

| Élément | Valeur (vérifiée en direct dans OPNsense) |
|---|---|
| Pare-feu | OPNsense, VM 2002, 10.2.0.1 |
| Moteur | Suricata (Services > Intrusion Detection) |
| Mode | **Netmap (IPS) = blocage actif** depuis le 4 déc. ~19:46 (avant : PCAP/IDS, voir section 2) |
| Politique IPS | Policy « ips drop attack response » : règles emerging-attack_response passées de Alert à **Drop** |
| Interface surveillée | **LAN** (10.2.0.0/24) |
| Règles | ET open / emerging-attack_response (installé 04/12 17:54 UTC) |
| Logs | « Enable syslog alerts » coché, donc envoyés au collecteur rsyslog d'APP02 |

État avant la mission : Suricata présent mais désactivé (interface WAN, aucune règle).
Phase 1 (détection) sans changement de règles ; phase 2 (règles) en section 3.

## 2. Test de détection

- **Depuis** : AD01 (10.2.0.10), navigateur Edge.
- **Action** : requête HTTP `http://neverssl.com/uid=0(root)`. Le texte `uid=0(root)` imite la réponse
  d'une commande `id` lancée en root sur une machine compromise.
- **Règle attendue** : SID 2100498 « GPL ATTACK_RESPONSE id check returned root ».
- Note : le site de test habituel testmynids.org ne marche plus (domaine parqué), d'où ce test équivalent.

### Résultat dans OPNsense (Services > Intrusion Detection > Alerts) : PASS

| SID | Action | Interface | Source | Destination | Alerte |
|---|---|---|---|---|---|
| 2100498 | allowed | LAN | 10.2.0.10:53463 | 34.223.124.45:80 | GPL ATTACK_RESPONSE id check returned root |

« allowed » = le trafic est passé (mode détection), l'alerte est bien levée.
Capture : `alerte-opnsense.png`

### Résultat dans le collecteur syslog d'APP02 : PASS

Commande sur APP02 : `grep -r 2100498 /var/log/remote/`

```
/var/log/remote/OPNsense.internal.log:Dec  4 18:05:41 OPNsense.internal suricata[52050]: [1:2100498:7]
GPL ATTACK_RESPONSE id check returned root [Classification: Potentially Bad Traffic] [Priority: 2]
{TCP} 10.2.0.10:53463 -> 34.223.124.45:80
```

Capture : `alerte-syslog-app02.png`

## 3. Règles de pare-feu : avant / après

**Avant** (état réel vérifié) : LAN = seulement « Default allow LAN to any » (IPv4 + IPv6). WAN = aucune règle.

**Après** (appliqué et testé le 4 décembre, ~19:30 heure de Paris), sur LAN, dans cet ordre, au-dessus du « Default allow » :

| # | Action | Proto | Source | Destination | Port | Description dans OPNsense |
|---|---|---|---|---|---|---|
| R1 | Block + log | TCP | LAN net | ! LAN net | 445 | bloque smb sortant |
| R2a | Block + log | TCP | LAN net | ! LAN net | 21 | bloque ftp sortant |
| R2b | Block + log | TCP | LAN net | ! LAN net | 23 | bloque telnet sortant |
| R3a | Pass + log | TCP/UDP | 10.2.0.10 (AD01) | ! LAN net | 53 | dns autorise dc un |
| R3b | Pass + log | TCP/UDP | 10.2.0.11 (AD02) | ! LAN net | 53 | dns autorise dc deux |
| R4 | Block + log | TCP/UDP | LAN net | ! LAN net | 53 | bloque dns sortant |
| R7 | Pass + **log activé** | any | LAN net | any | any | Default allow LAN to any rule (existante) |

Capture : `regles-lan-finales.png`. WAN non modifié (rien d'ouvert, port du futur VPN de Thomas non touché).

## 4. Tests (depuis APP02, 10.2.0.21)

| Test | Commande | Attendu | Résultat |
|---|---|---|---|
| SMB sortant | `nc -zv -w3 1.1.1.1 445` | bloqué | timed out + log « bloque smb sortant » : **PASS** |
| FTP sortant | `nc -zv -w3 1.1.1.1 21` | bloqué | timed out + log « bloque ftp sortant » : **PASS** |
| Telnet sortant | `nc -zv -w3 1.1.1.1 23` | bloqué | timed out + log « bloque telnet sortant » : **PASS** |
| DNS direct vers Internet | `nslookup example.com 1.1.1.1` (et 8.8.8.8) | bloqué | « no servers could be reached » + log « bloque dns sortant » : **PASS** |
| DNS normal (via les DC) | `nslookup github.com` | marche | résolu (74.161.79.192) : **PASS** (les DC sortent bien grâce à R3) |
| HTTPS sortant | `nc -zv -w3 1.1.1.1 443` | marche | succeeded : **PASS** |

Capture des blocages dans Firewall > Log Files > Live View : `blocages-log.png` (et `r1-smb-bloque.png`).

### Rien de cassé

- Interface OPNsense depuis AD01 : OK (toutes les modifs ont été faites avec).
- Apps : APP02 8081 et 8082 (OrangeHRM) répondent, APP01 443 répond (`nc -zv`).
  Le trafic entre VM du LAN ne passe pas par le pare-feu, donc ces règles ne peuvent pas le gêner.
- Logs : sur APP02, `/var/log/remote/` AD01.log, grp2-app01.log et OPNsense.internal.log mis à jour à 18:29/18:30 UTC, juste après les changements.

### Retour arrière

Firewall > Rules > LAN : décocher/supprimer la règle concernée, puis « Apply changes ». Aucune autre configuration n'a été modifiée.

## 4bis. IPS (blocage par Suricata) : activé et testé

Fait le 4 décembre vers 19:45 (heure de Paris), avec l'accord d'ABDE sur le risque.

**Préparation**
- Retour arrière prêt avant de commencer, sans dépendre du LAN : console OPNsense ouverte dans Proxmox (VM 2002), shell root.
- Offloads matériels vérifiés (Interfaces > Settings) : checksum, TSO et LRO déjà désactivés.

**Changements**
1. Services > Intrusion Detection > Policy : nouvelle politique « ips drop attack response » (ruleset emerging-attack_response, action Alert -> **Drop**), Apply.
2. Administration > Settings : Capture mode **PCAP live mode (IDS) -> Netmap (IPS)**, interface LAN, Apply.

**Test d'attaque (depuis APP02, 10.2.0.21)** : même déclencheur qu'en section 2 (`uid=0(root)`), envoyé vers testmynids.org.

| Test | Résultat | Verdict |
|---|---|---|
| Requête avec `uid=0(root)` | `curl: (28) Operation timed out after 15000 milliseconds with 0 bytes received` | **bloquée : PASS** |
| Même site, requête normale (`curl -i testmynids.org`) | `HTTP/1.1 200 OK` | passe : **PASS** (seul le trafic malveillant est coupé) |
| Alerte OPNsense (Alerts) | SID 2100498, Action **blocked**, LAN, 10.2.0.21:59994 -> 103.224.182.211:80 (les alertes du test IDS restent « allowed ») | **PASS** |
| Alerte dans le SIEM (APP02) | `Dec 4 18:48:38 OPNsense.internal suricata[30084]: [Drop] [1:2100498:7] GPL ATTACK_RESPONSE id check returned root ... 10.2.0.21:59994 -> 103.224.182.211:80` | **PASS** |

Captures : `ips-attaque-bloquee.png`, `ips-alerte-blocked-opnsense.png`, `ips-drop-syslog-apps-ok.png`, `ips-trafic-normal-ok.png`.

**Rien de cassé (vérifié après passage en IPS, 18:49-18:50 UTC)**
- Interface OPNsense depuis AD01 : OK (pages Administration et Alerts chargées après l'Apply).
- DNS : `nslookup github.com` depuis APP02 résolu (140.82.121.4) : OK.
- Internet : `nc -zv -w3 1.1.1.1 443` succeeded, HTTP normal 200 OK : OK.
- Apps : APP02 8081 et 8082 (OrangeHRM) et APP01 443 répondent (`nc -zv`) : OK.
- Logs : `/var/log/remote/` AD01.log (18:49), grp2-app01.log (18:50), OPNsense.internal.log (18:50) toujours mis à jour : OK.

Le réseau n'a pas cassé, donc **pas de retour en IDS**.

**Retour arrière si besoin** : Administration > Capture mode = PCAP live mode (IDS), Apply. Si l'interface web ne répond plus : console OPNsense dans Proxmox, shell (option 8), `configctl ids stop`, puis repasser en PCAP depuis le web.

## 5. Ce qui n'a pas été fait, et pourquoi

- **R5/R6 (accès admin au pare-feu seulement depuis AD01)** : ~~non appliqué~~ **fait le 6 décembre, voir section 7.**
- **Ports 135/139 (NetBIOS/RPC)** : seul 445 est bloqué (port SMB principal). On peut cloner R1 pour 139 et 135 si besoin.
- **R8 (WAN)** : rien à ajouter. Vérifié le 6 décembre : sur le WAN, seule la règle « Allow OpenVPN WAN » (UDP 1194) est ouverte ; l'interface admin n'est pas joignable depuis le WAN ni depuis le VPN.

## 6. Limites

- IPS : seules les règles attack_response sont en Drop. Netmap sur carte virtio : si un jour le LAN devient lent ou instable, repasser en PCAP (retour arrière ci-dessus).

- Une seule famille de règles chargée (attack_response) pour rester léger. On peut ajouter
  emerging-scan, emerging-malware, etc. dans l'onglet Download.
- Seul le LAN est surveillé. Le trafic entre deux VM du LAN (par ex. AD01 vers APP02) ne passe pas par le pare-feu, donc il n'est pas vu.
- Mise à jour automatique des règles non planifiée (onglet Schedule).

## 7. Accès à l'interface admin OPNsense limité (R5/R6) : fait et testé

Fait le 6 décembre 2026 vers 00:15 (heure de Paris), avec l'accord d'ABDE, depuis AD01.

**Avant (vérifié en direct, 5 déc. 23:56)**
- Règle automatique « anti-lockout » : `pass in quick on vtnet0 from any to (self) port 80/443`, donc tout le LAN ouvrait l'interface.
- Test depuis APP02 (10.2.0.21) : `curl -k https://10.2.0.1` = **200**, `http://10.2.0.1` = 301.
- Connexions admin réussies (journal d'audit) : seulement root depuis AD01 (10.2.0.10), plus 10.2.0.250 (carte réseau temporaire de la VM 2005, supprimée depuis).
- WAN et VPN : interface admin déjà non joignable (pas de règle qui l'ouvre).

**Changements**
1. Firewall > Aliases : `ADMINS_FW` (hôtes 10.2.0.10, 10.2.0.11) et `GUI_FW` (ports 443, 80).
2. Firewall > Rules > LAN, tout en haut :

| # | Action | Proto | Source | Destination | Port | Description |
|---|---|---|---|---|---|---|
| R5 | Pass + log | TCP | ADMINS_FW (AD01, AD02) | This Firewall | GUI_FW (443, 80) | admin GUI autorise AD01 AD02 |
| R6 | Block + log | TCP | LAN net | This Firewall | GUI_FW (443, 80) | bloque admin GUI autres |

3. Firewall > Settings > Advanced : « Disable anti-lockout » coché (sinon la règle automatique laisse passer tout le LAN avant R6).

Règles réellement chargées (`pfctl -sr` sur la console, 23:15 UTC) :
```
pass in log quick on vtnet0 inet proto tcp from <ADMINS_FW> to (self) port = https
pass in log quick on vtnet0 inet proto tcp from <ADMINS_FW> to (self) port = http
block drop in log quick on vtnet0 inet proto tcp from (vtnet0:network) to (self) port = https
block drop in log quick on vtnet0 inet proto tcp from (vtnet0:network) to (self) port = http
```
(plus de règle « anti-lockout from any »).

**Tests après (6 déc. 00:16 heure de Paris)**

| Test | Résultat | Verdict |
|---|---|---|
| Interface OPNsense depuis AD01 (admin) | pages rechargées (Services, Rules) après l'Apply | **PASS** |
| APP02 -> https://10.2.0.1 et http://10.2.0.1 | `gui443=000 gui80=000` (timeout) | **bloqué : PASS** |
| Blocage visible dans le SIEM (APP02) | `filterlog ... vtnet0,match,block,in,... 10.2.0.21,10.2.0.1,59510,80` dans `/var/log/remote/OPNsense.internal.log` | **PASS** |
| DNS depuis APP02 | `getent hosts nextcloud.ecorp.local` = 10.2.0.20 | **PASS** |
| Internet depuis APP02 | `https://www.debian.org` = 200 | **PASS** |
| Apps | OrangeHRM via LB01 `10.2.0.30:8082` = 302, Vaultwarden `10.2.0.21:8081` = 200 | **PASS** |
| VPN / IPS | services openvpn et suricata « running » (System > Diagnostics > Services), logs openvpn_server1 toujours reçus dans le SIEM (23:17 UTC) | **PASS** |

**Retour arrière**
- Depuis AD01 : Firewall > Settings > Advanced, décocher « Disable anti-lockout », Save ; supprimer R5/R6 si besoin.
- Si plus aucun accès web : console OPNsense dans Proxmox (VM 2002), option 8 (shell), `pfctl -d` (coupe le filtrage le temps de corriger), puis recocher l'anti-lockout depuis le web et `pfctl -e`.

**Note pour Thomas** : pour administrer OPNsense, passer par AD01 ou AD02. Son accès VPN n'a pas changé (le VPN n'avait déjà pas accès à l'interface admin).
