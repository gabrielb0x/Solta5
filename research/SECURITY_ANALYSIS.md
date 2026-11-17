# Analyse de sécurité — chaîne de mise à jour du MCU (Xiaomi Electric Scooter 5 Pro)

> **Cadre.** Appareil personnel, audit **défensif**. Analyse **statique** (désassemblage)
> + **émulation** (Unicorn) uniquement. Aucune écriture sur matériel réel, aucun flash
> d'image modifiée, aucune action sur moteur / freinage / batterie. Tous les PoC sont
> **non destructifs** (lecture seule du binaire + exécution émulée).
>
> **Image analysée.** `tests/fixtures/mcu_0007.bin` == `firmware_ota/c0f78c49…_mcu_xiaomi.scooter.5pro.bin`,
> 150 841 octets, **md5 `c0f78c49f322bd3d71fea19c90241882`** (image OTA MCU **officielle signée**, v`0007`).
> *Non* analysé : `research/custom_mcu/patched_mi5pro_firmware.bin` (expérience de bridage moteur, hors sujet).
>
> **Date.** 2026-10-23. **Outils.** capstone 5.0.7, unicorn 2.1.4 (via `requirements-dev.txt`).
> **Convention d'adresses.** On cite des **offsets fichier** (convention du dépôt / de
> l'émulateur : `run_func(0x1f600)` = offset 0x1f600). L'adresse d'exécution vaut
> ≈ `0x08000000 + offset` derrière un en-tête OTA de ~0x1000 octets (table de vecteurs
> réelle à l'offset 0x1000 : `SP=0x20004e40`, reset=`0x0800315d`). **Tous les constats
> ci-dessous sont indépendants de la base** : les recherches de références testent toutes
> les formes de base/décalage et la recherche d'octets bruts couvre tout le fichier.
>
> **Reproduction.** `python research/custom_mcu/dfu_chain_probe.py` (rejoue A/B/C ci-dessous).

---

## Question posée

1. **(F1)** La procédure **DFU filaire** du MCU vérifie-t-elle réellement la **signature
   RSA** du firmware avant activation, ou repose-t-elle seulement sur `sign_rand` ?
2. **(élargi)** Une mise à jour du firmware MCU **entièrement par Bluetooth** (sans fil
   au MCU) est-elle techniquement possible ? Le BLE peut-il atteindre **indirectement** la
   procédure DFU filaire ? La vérification cryptographique est-elle **systématique** ?
   Quels contrôles empêchent l'installation d'un firmware non officiel, et sont-ils des
   **limites architecturales** ou de **vraies failles exploitables** ?

---

## Verdict (TL;DR)

- **PROUVÉ.** L'image OTA du MCU ne contient **aucun code accessible** qui référence la
  console DFU texte (`down dfu_verify` / `dfu_active` / …), la **S-box AES** ni la table
  **Rcon** de `sign_rand`. Ces données existent dans l'image mais sont **inertes** (jamais
  adressées par aucune instruction, prouvé statiquement *et* en émulation).
- **PROUVÉ.** L'image ne contient **aucune primitive de signature asymétrique ni de hachage
  cryptographique** (pas de SHA-256/SHA-1/MD5, pas de constantes NIST P-256, pas de bloc
  haute-entropie type module RSA). Sa seule intégrité est **CRC16-XMODEM + CRC32**. Elle
  contient en revanche un **pilote d'écriture flash FMC** (auto-flash).
- **CONCLUSION F1.** La question « RSA vs `sign_rand` » **ne peut pas être tranchée à partir
  de `mcu_0007.bin`** : le code qui authentifie/active (console DFU + `sign_rand` + toute
  vérif de signature) **n'est pas dans l'image OTA**. Il réside dans le **bootloader
  résident du MCU**, non distribué dans l'OTA et non disponible ici (**limite
  architecturale**, pas une faille).
- **CONCLUSION (élargi).** Une voie BLE→MCU existe bel et bien (Mi Home a déjà mis à jour
  le MCU par radio, cf. `docs/DFU.md` §6), mais le **verrou cryptographique est en amont,
  dans la puce BLE** (vérif de l'enveloppe Mijia/RSA de l'OTA ; rejet `status 6` observé
  sur image modifiée). Le MCU lui-même n'ajoute qu'un CRC. **Aucune faille exploitable
  n'a été trouvée** permettant d'installer un firmware MCU modifié par BLE ; les obstacles
  constatés sont **architecturaux**. Une inconnue subsiste (le bootloader) qui ne peut
  être levée que par un dump SWD (physique, probablement bloqué par RDP — hors cadre).

---

## Méthode et contrôle de validité

Trois mesures indépendantes (script `research/custom_mcu/dfu_chain_probe.py`) :

- **[A] Références croisées statiques (capstone).** Pour chaque offset pair de tout le
  fichier : résolution des littéraux `ldr Rd,[pc,#x]`, des paires `movw/movt` et des `adr`,
  sous **toutes** les formes de base (0, `0x08000000`, ± décalage 0x1000). On compte les
  références vers la console DFU, la S-box et la table Rcon.
- **[B] Inventaire des primitives crypto (recherche d'octets).** Présence des constantes
  SHA/MD5, des constantes strictes P-256, des clés de déverrouillage FMC GD32, des polynômes
  CRC.
- **[C] Balayage dynamique par hook de lecture (unicorn, `emulator/mcu_emu.py`).** Exécution
  de chaque prologue de fonction avec arguments pointeurs valides + hook de lecture sur les
  régions console / S-box / Rcon.

**Contrôle positif (anti-erreur d'outil).** Le même scanner [A] trouve **15 références** à
l'adresse RAM `0x20000a43` (base de descripteurs utilisée par l'ordonnanceur `0x1f600`,
offsets 0x1f1f6, 0x1f210, …). L'outil fonctionne : le **0 référence** vers les tables DFU
est donc un résultat réel, pas un artefact. Idem [C] : le hook se déclenche bien (sanity
check : lecture directe des régions renvoie `646f776e`="down", `637c777b`=S-box,
`8d010204`=Rcon), mais **0 fonction** sur 567 ne lit ces régions.

---

## Architecture de la chaîne de mise à jour (rappel documenté)

Deux cerveaux : **BLE RTL8762C** (firmware APP chiffré AES, clé en OTP → illisible
statiquement) et **MCU GD32** (image non chiffrée, seulement signée). Voies de MAJ connues
(`docs/DFU.md`) :

| Voie | Transport | Cible | Acteur du verrou de signature |
|---|---|---|---|
| OTA BLE (sans fil) | GATT `0x0017`/`0x0018`, opcodes 2/5/6 | MCU (via la puce BLE) | **Puce BLE** : vérifie l'enveloppe `MITFOTA` (RSA Mijia). `switchFirmware(6)` ; `status 6` = rejet observé |
| Console DFU filaire | UART MCU 19200 8N1, texte `down …` | MCU (bootloader) | **Bootloader MCU** (`sign_rand`, `dfu_verify`/`dfu_active`) — **hors image OTA** |
| 5A-frames | USART3 | puce BLE | puce BLE |
| SWD/ST-Link | connecteur service | flash brute MCU | **aucun** (mais RDP probable) |

La MAJ MCU-par-BLE fonctionne (prouvé terrain, `docs/DFU.md` §6 : `2.5.3_0011/0006` →
`2.7.0_0015/0007`) : la puce BLE reçoit l'image MCU puis **la retransmet au MCU par
USART3**, et le MCU **se flashe lui-même**.

---

## Constats détaillés

### C1 — La console DFU filaire et `sign_rand` ne sont PAS dans l'image OTA  · **PROUVÉ**

**Fait.** Les verbes de la console DFU sont présents comme chaînes à l'offset **0x1893c**,
pas de 0x32 : `down rd_info\r` (0x1893c), `down get_ver\r` (0x1896e), `down dfu_active\r`
(0x189a0), `down nvm_write` (0x189d2), `down wr_info` (0x18a04), `down dfu_verify\r`
(0x18a36), `down ok\r` (0x18bf8) ; réponses `ok\r` (0x18a9a), `error\r` (0x18acc). La
**S-box AES standard** est à **0x24187** (`63 7c 77 7b f2 6b 6f c5 …`, unique dans le
fichier) et la table **Rcon/puissances GF** à **0x24387** (`8d 01 02 04 08 10 20 40 80 1b 36`).
La **table de régions** ASCII (« 6055060555… ») est à **0x24169**.

**Preuve d'absence de référence.** Aucune instruction de tout le fichier (en-tête + code +
trailer, chaque offset pair) ne forme l'adresse de ces tables, sous aucune base (0 /
`0x08000000` / ± 0x1000) : scan [A] = **0** réf (ldr-lit, movw/movt, adr) ; recherche
d'octets bruts des adresses candidates = **0** occurrence (donc pas non plus de pointeur
stocké, ni de source memcpy vers la RAM). Balayage dynamique [C] = **0** lecture sur 567
fonctions. Contrôle positif OK (15 réf à `0x20000a43`).

**Interprétation (HYPOTHÈSE forte).** `mcu_0007.bin` est **l'image applicative OTA** (sa
table de vecteurs est à 0x1000 ; il n'y a pas de 2ᵉ table de vecteurs « bootloader »). La
console DFU + `sign_rand` s'exécutent donc depuis le **bootloader résident** du MCU, en
flash séparée programmée en usine, **non incluse dans l'OTA**. Les copies présentes dans
l'image OTA sont des **données mortes** (vestige du SDK partagé app/bootloader).

**Conséquence pour F1.** La décision finale de `dfu_verify`/`dfu_active` (RSA ? ou seulement
`sign_rand` ?) **n'est pas traçable dans cette image** : le code décisionnel n'y est pas.
Le dépôt (`docs/DFU.md` §7) a correctement localisé la S-box/Rcon *par signature d'octets*,
mais l'implication que l'app MCU calcule `sign_rand` avec elles est **réfutée pour l'image
OTA**. Trancher F1 exigerait le **dump du bootloader** (SWD) — hors cadre.

### C2 — L'image OTA n'a aucune vérification cryptographique ; intégrité = CRC  · **PROUVÉ**

Inventaire [B] :

| Primitive | Dans l'image OTA |
|---|---|
| S-box AES / Rcon | présentes (0x24187 / 0x24387) mais **non référencées** (cf. C1) |
| SHA-256 (H0 `6a09e667`, K0 `428a2f98`), SHA-1 (`5a827999`), MD5 (`67452301`) | **ABSENTES** |
| Constantes strictes NIST P-256 (b `5ac635d8…`, Gx `6b17d1f2…`, n `…a7179e84`) | **ABSENTES** |
| Bloc haute-entropie ≥64 o (module RSA / clé publique) | **aucun** |
| CRC16-XMODEM (poly `0x1021`) | présent, utilisé 30× |
| CRC32 (poly `04c11db7`) | routine calculée à **0x1a838** (réf poly 0x1a83e) |
| Clés FMC GD32 (`45670123`/`cdef89ab`) | présentes (0x06384/0x0638c) |

⇒ L'image OTA **ne peut pas vérifier une signature** (ni hachage sûr ni crypto asymétrique).
Son seul contrôle d'intégrité est le **CRC** (cohérent avec `docs/DFU.md` : CRC32 du fichier
côté device, CRC16-XMODEM-BE par chunk).

### C3 — L'app MCU sait écrire sa propre flash, sans verrou crypto  · **PROUVÉ**

Pilote **FMC** (contrôleur flash GD32, `0x40022000`) à **0x061d4–0x063c0** : 33 accès au bloc
registre, déverrouillage par clés `0x45670123`/`0xcdef89ab` chargées à **0x06378**. Appelé
depuis ~29 sites (0x07e02, 0x08102, 0x0a9b4, 0x0e6a0, 0x10c7a, …).

Exemple de boucle de programmation (appelant **0x07e00**) :
```
0x07e02  bl 0x6378            ; FMC unlock (clés)
         boucle r7: 0..r4 pas 4
0x07e2e    bl 0x7fd4          ; lecture 4 octets (big-endian) du buffer source r5
0x07e3a    bl 0x6304          ; FMC program word (dest, mot)
0x07e42    cmp r0, #6         ; test du STATUT MATÉRIEL FMC (fin d'écriture) — pas crypto
0x07e5e  bl 0x62d4            ; FMC lock
```
**Aucun contrôle de signature/hachage** n'encadre l'écriture : seul le **statut matériel
FMC** est testé. Le filtre « firmware officiel » n'est donc pas ici — il est **en amont**
(la source des données). Aucune délégation vers un vérifieur externe : **0** `SVC` crypto
pertinent (4 SVC isolés), **0** appel vers la région en-tête/bootloader (les 149 `BL` « bas »
visent des helpers compilateur à 0x1150–0x11d6, pas un bootloader).

### C4 — Le verrou sans-fil est dans la puce BLE, pas dans le MCU  · **PROUVÉ (device) + HYPOTHÈSE (localisation)**

**Fait (documenté, terrain).** Côté OTA BLE, une image MCU modifiée est **rejetée au commit**
(`switchFirmware`, `status 6`), alors que les fragments montent sans contrôle par-fragment
(`docs/DFU.md` §4, `MODIFIABLE_OPTIONS.md`). **Fait (ce document).** Le MCU n'a aucune crypto
de signature (C2). **Déduction.** La vérification d'enveloppe `MITFOTA` (RSA Mijia ; cf.
trailer `MITFOTA` @0x24807, `docs/DFU.md` §2) est faite par la **puce BLE** avant de pousser
l'image au MCU. (La note F1 antérieure parlait d'« ECDSA P-256 » côté sans-fil : l'absence
totale de P-256 *dans le MCU* confirme que ce contrôle, quel que soit l'algorithme exact,
**n'est pas côté MCU** — il est dans la puce BLE, dont le firmware est chiffré et non
analysable statiquement : **limite architecturale**.)

---

## Réponses précises aux questions

**Q1 — F1 : la DFU filaire vérifie-t-elle la signature RSA, ou seulement `sign_rand` ?**
Indéterminable depuis `mcu_0007.bin` : le code de `dfu_verify`/`dfu_active`/`sign_rand`
**n'est pas dans l'image OTA** (C1). On a cependant prouvé que **l'image OTA, elle, ne
contient aucune vérif RSA/ECDSA/SHA** (C2). Donc : soit le bootloader fait une vraie vérif
asymétrique (inconnue), soit la « poignée » filaire se limite à `sign_rand` (symétrique,
dérivable de l'image publique + UART, cf. constat F2 antérieur) + un CRC. **Trancher exige
le dump du bootloader (SWD).**

**Q2 — Le BLE peut-il atteindre indirectement la DFU filaire ?**
Oui *fonctionnellement* : la MAJ MCU-par-BLE passe par la puce BLE qui pousse l'image au MCU
par USART3 (`docs/DFU.md` §6). Que ce canal interne soit *exactement* la console `down …`
du bootloader ou un autre protocole n'est pas visible ici (code dans la puce BLE + bootloader
MCU). **La sécurité de cette voie se résume à : (a) la vérif d'enveloppe de la puce BLE
(C4), et (b) ce que vérifie le bootloader MCU (inconnu).** Le MCU applicatif n'ajoute rien
(C2/C3).

**Q3 — La vérification cryptographique est-elle systématique ?**
Côté MCU applicatif : **non — elle est absente** (seulement CRC). Côté sans-fil : un verrou
**existe et tient** au `switchFirmware` (puce BLE, C4). La robustesse globale **dépend donc
d'un seul maillon** (la puce BLE), non analysable ici.

**Q4 — Une faiblesse permet-elle d'installer un firmware MCU modifié ?**
**Aucune faille exploitable trouvée** par voie logicielle/BLE dans le périmètre analysable.
Les obstacles sont **architecturaux** : (i) firmware BLE chiffré (clé OTP) → logique de
vérif non atteignable ni contournable statiquement ; (ii) rejet `status 6` au commit sur
image modifiée ; (iii) code DFU/crypto du MCU hors de l'image OTA ; (iv) voie SWD =
physique, et RDP très probable (bloquerait dump *et* réécriture propre). **Non prouvé** et
**non recommandé** d'aller plus loin sans ouvrir le matériel.

---

## Limite architecturale vs faille exploitable

| Observation | Nature |
|---|---|
| Firmware BLE chiffré (clé OTP) → vérif d'enveloppe inauditable | **Limite architecturale** |
| `switchFirmware` rejette l'image modifiée (`status 6`) | **Contrôle efficace** (barrière) |
| MCU applicatif sans crypto de signature (CRC seul) | **Limite de conception**, pas une faille : le verrou est délégué en amont (puce BLE) |
| Console DFU + `sign_rand` hors image OTA (bootloader) | **Limite d'analyse** (dump SWD requis) |
| Écriture flash FMC sans verrou crypto local | **Attendu** (l'auto-flash OTA l'exige) ; non exploitable sans franchir le verrou amont |
| `sign_rand` = handshake symétrique dérivable (si c'est le seul verrou filaire) | **Faiblesse potentielle** *du bootloader* — **non confirmée ici**, voie **physique** uniquement |

Aucune de ces observations n'est une faille **exploitable à distance** permettant un firmware
MCU modifié. La seule faiblesse *potentielle* (poignée filaire symétrique) est **non
confirmée** (code bootloader absent) et **purement filaire/physique**.

---

## Reproduction (non destructif)

```bash
pip install -r requirements-dev.txt          # capstone, unicorn
python research/custom_mcu/dfu_chain_probe.py # rejoue A (xrefs) + B (crypto) + C (sweep émulé)
```
Sorties attendues : contrôle positif = 15 réf à `0x20000a43` ; réf console/S-box/Rcon = **0**
(statique et dynamique) ; SHA/MD5/P-256 = **ABSENT** ; clés FMC = présentes.

---

## Pour aller plus loin (hors cadre, non effectué)

Seule la **récupération du bootloader MCU** (lecture flash `0x08000000`→app via **SWD/ST-Link**
sur le connecteur de service) permettrait de trancher F1 (le `dfu_verify` du bootloader
fait-il une vérif asymétrique ou seulement `sign_rand`+CRC ?). Cela suppose d'**ouvrir le
matériel** et de contourner **RDP** (probable), ce qui **efface la flash** et casse la
restauration — **irréversible**. **Non recommandé, non effectué.** Aucune action sur
moteur/freinage/batterie. Aucun flash d'image modifiée sur trottinette réelle.

---
---

# Élargissement (2026-10-23, suite) — chaîne de confiance BLE → MCU

> **Pourquoi cette suite.** Le rejet `status 6` au commit (puce BLE) ne prouve **pas** que
> *tous* les chemins sont sûrs. Cette partie attaque les deux voies que `status 6` ne couvre
> pas : **(1)** le MCU *applicatif* peut-il être amené à programmer un firmware arbitraire
> (voie « auto-flash ») ? **(2)** l'ingestion BLE→MCU (parseur USART3) est-elle *memory-safe*
> — une corruption mémoire étant le seul moyen de contourner (1) : détourner le flux puis
> appeler directement le primitif FMC (les bornes sont de simples fonctions, **pas un MPU**).
>
> **Méthode.** Statique (679 fonctions désassemblées dans `research/functions_mcu/`) +
> **émulation Unicorn** de l'image officielle. **Reproduction :**
> `python research/custom_mcu/ble_mcu_trust_probe.py` (rejoue A + B ci-dessous ; se termine
> par `assert`). Toujours non destructif, aucune écriture matériel.

## C5 — Le sous-système flash/OTA *applicatif* est verrouillé par bornes ; le bootloader est ininscriptible · **PROUVÉ (statique + émulation)**

L'image OTA contient bien un **sous-système flash/OTA applicatif** (cluster « code B »,
`~0x057a0–0x0c414`) — distinct de la console texte `down …` (bootloader, cf. C1). Son
**intégralité de surface d'écriture flash** est :

| Primitif | Rôle | Borne imposée |
|---|---|---|
| `0x07e98` | effacement de page FMC | dest ∈ **[0x08003000, 0x0801FFFF)**, aligné 2 Ko, sinon refus |
| `0x080ac` | validateur d'écriture | même fenêtre + `len ≤ 0x800` + aligné 4 |
| `0x0a960` | program-word | zone **[0x0801F000, 0x0801FFFF)** en dur |
| `0x0aa18` | program-word | zone **[0x0801C800, 0x0801D7FF)** en dur |

**Le primitif lui-même refuse d'écrire la zone [0x08000000, 0x08003000)** = les 12 Ko du
**bootloader résident** (où vivent `dfu_verify`/`sign_rand`, C1) **et** tout ≥ `0x0801FFFF`.
Les **seuls** `program-word` sont `0x0a960` / `0x0aa18`, tous deux à **destination codée en
dur** (zones NVRAM/métadonnées). Les appelants d'effacement/écriture sont **tous internes** —
`0x0acce` (journal circulaire de métadonnées OTA, enregistrements 56 o + CRC-16/CCITT),
`0x0ad9e`, `0x07d6c`→`0x07e70`, `0x0bf4c`→`0x0ddc4`, `0x15b84`→`0x15df4` — à **destination
calculée ou fixe, jamais pilotée par un payload BLE/USART3**. `0x057a0` est un **auto-contrôle
CRC-32** de la flash au boot (pas une signature).

**Émulation [A] (confirmation à l'exécution).** On appelle `0x07e98`/`0x080ac` avec des
destinations hostiles en hookant le bloc registre FMC `0x40022000` :

```
page erase 0x07e98(dest):
   bootloader 0x08000000 / 0x08002800 ....... 0 écriture FMC  [BLOQUÉ]
   hors fenêtre 0x08002fff / 0x08020000 ...... 0 écriture FMC  [BLOQUÉ]
   non aligné 0x08010001 ..................... 0 écriture FMC  [BLOQUÉ]
   in-window aligné 0x08010000 ............... 3 écritures FMC [atteint le HW]
validateur 0x080ac(dest,src,len):
   boot / len>2Ko / non aligné / fin OOB ..... 0 écriture FMC  [BLOQUÉ]
   in-window 0x08010000 len 0x100 ............ 3 écritures FMC [atteint le HW]
```

⇒ **La puce FMC n'est même pas déverrouillée** pour une cible hors fenêtre : le déverrouillage
(`0x45670123`/`0xcdef89ab`) n'apparaît que pour une page in-window alignée. **Aucun chemin,
dans l'app, ne permet d'écrire le bootloader ni du code arbitraire, ni avec un contenu
attaquant.** (Correctif de carte : `0x08884`/`0x07ee8`/`0x07fdc`, étiquetés « BLE data-frame
receiver » dans `MCU_MAP`, sont en réalité des **helpers de lecture/comparaison de page 2 Ko**
— tampon de pile `0x804`, borne `offset+len ≤ 0x800` — appelés par la **boucle d'entretien
périodique** `0x01df4`→`0x0c368`, **sans aucun accès USART/GATT**. Ce ne sont pas des
récepteurs réseau.)

## C6 — L'ingestion BLE→MCU (parseur USART3) est bornée et memory-safe · **PROUVÉ (statique) + CORROBORÉ (émulation)**

La voie par laquelle des octets BLE atteignent le MCU est l'**USART3** (`0x40004800`). Chaîne :
ISR `0x1e480` → anneau **3 slots × 150 o @`0x20000881`** → parseur `0x1e9e0` → records de
contexte @`0x200010B5` (pas 0x96). **Chaque longueur/offset est validé contre le pas de 150 :**

- **Validateur de trame `0x03838`** : `len = u16[trame]` vérifié **`6 ≤ len ≤ 0x82`** (≤130) ;
  magie `octet==0x90` ; **octet de longueur interne vérifié `< 0x96` (150)** (`0x38ae`) ; **CRC
  vérifié** (`0x3c4c`) *avant* usage ; puis `memcpy(slot+4, trame+6, len_interne<150)` dans un
  slot de 150 o. Copie **bornée**.
- **Dispatch `0x21b52`** : computed-goto à **index borné** — lit un octet `count` inline,
  `cmp idx,count ; bhs` ⇒ tout index hors plage retombe sur l'entrée `null`, **pas d'OOB**.
- **Machines de slot `0x131fc`/`0x13284`** : rejettent `stride > 0x96`.
- **ISR `0x1e480`** : **1 octet par interruption**, slot = `head×150`, état via dispatch borné.

⚠️ L'anneau finit exactement à `0x20000881 + 3×150 = 0x20000a43 = DESC_BASE` (**table de
descripteurs de l'ordonnanceur** `0x1f600`) : un débordement du slot 2 détournerait le dispatch.

**Émulation [B] (test de robustesse).** On remplit les 3 slots de trames hostiles (octet de
commande ∈ `@ G K c A a 0x00 0x74 0x63 0x51 0x54 0x5a 0xff`, reste = `0xff`) × `head`∈{0,1,2}
× `toggle`∈{0,3,7} = **117 combinaisons**, et on exécute `0x1e9e0` :

```
faults (UcError) ............................. 0   (lectures périph non mappées, pas d'overflow)
écritures dans la table de descripteurs ...... 0
empreinte invariante à l'entrée ? ............ True (remplissage 0x01 vs 0xff → MÊMES adresses)
adresse d'écriture la plus haute ............. 0x20017ffc  (pile ; anneau/DESC intacts)
```

⇒ Le parseur **ne déborde jamais** l'anneau vers les descripteurs, et son **empreinte
d'écriture est identique** que l'on remplisse de `0x01` ou de `0xff` : **les octets attaquant
ne changent pas où le parseur écrit** → copies de taille fixe, **non pilotées par la longueur**.

## C7 — Réconciliation : où se fait réellement le flash firmware

L'app n'a **ni** récepteur de firmware en vrac **ni** primitif d'écriture arbitraire (C5). La
MAJ MCU-par-BLE (prouvée terrain, §6) ne peut donc écrire les ~150 Ko d'app que via le
**bootloader** : la puce BLE (après vérif d'enveloppe) place très probablement le MCU en **mode
bootloader** puis lui transmet l'image par USART3, et c'est le **bootloader** (hors image OTA)
qui programme et vérifie (`sign_rand`/signature). L'app ne gère que config/NVRAM/métadonnées
OTA, bornées (C5). La sécurité de la voie sans-fil repose donc sur **deux maillons hors de
portée statique** : (a) la vérif d'enveloppe de la **puce BLE** (chiffrée, clé OTP), (b) ce que
vérifie le **bootloader MCU** (SWD requis).

## Hypothèses de vulnérabilité — examinées, non supposées

| # | Hypothèse | Verdict | Preuve / Limite |
|---|---|---|---|
| H-A | L'app peut être pilotée pour flasher un firmware/adresse arbitraire | **RÉFUTÉ** | C5 + émulation [A] : toute cible hors fenêtre/non alignée/surdimensionnée ⇒ 0 écriture FMC ; `program-word` à destination codée en dur |
| H-B | Débordement du parseur USART3 → détournement de flux → appel FMC direct | **NON REPRODUIT** | C6 + émulation [B] : 0 écriture dans les descripteurs, empreinte invariante sur 117 cas. *Portée* : balaie l'état `byte[0x172]=1` mono-message ; n'épuise pas toutes les séquences multi-messages ni le remplissage octet-par-octet de l'ISR (borné **statiquement** seulement) |
| H-C | La puce BLE relaie des données **pilotées par le téléphone** dans les trames USART3 (blob config `@0x16aa`, série `0x97`, RTC) | **ATTEIGNABLE mais BORNÉ** | Même si du contenu téléphone atteint le parseur, `0x03838` borne tout (`len∈[6,130]`, interne `<150`, CRC). La **logique de forwarding de la puce BLE** est chiffrée ⇒ **limite d'analyse** |
| H-D | Le seul verrou filaire du bootloader est `sign_rand` (symétrique, dérivable de l'image publique + UID) | **POTENTIEL, non confirmé** | **Filaire/physique uniquement**, code **bootloader hors image** (C1). Sans rapport avec « entièrement par BLE » |

## Réponse à la question élargie (voie logicielle BLE → firmware MCU custom ?)

**Aucune voie logicielle crédible trouvée** dans le périmètre analysable. Les protections qui
l'empêchent sont **architecturales et se recoupent** : (i) l'app n'expose **aucun** primitif
d'écriture flash atteignable/orientable par l'attaquant (C5) ; (ii) l'ingestion USART3 est
**bornée/memory-safe** en émulation (C6) — pas de primitive de corruption pour contourner (i) ;
(iii) le flash firmware réel est **dans le bootloader** (hors image, C7) ; (iv) le verrou de
signature sans-fil est **dans la puce BLE** (chiffrée). Les **seules inconnues** sont le
bootloader MCU et le firmware de la puce BLE — toutes deux nécessitant du **matériel** (SWD /
sonde), hors cadre.

## Prochaines étapes concrètes (non effectuées — physiques / hors cadre)

1. **Dump SWD du bootloader MCU** `[0x08000000, 0x08003000)` → trancher H-D et voir la vraie
   routine de flash + sa vérif. *Bloqué par RDP probable (efface la flash) ; ouvre le matériel.*
2. **Sonde USART3 (PB10/PB11) pendant une vraie MAJ MCU-par-BLE** (lecture seule) → confirmer
   l'entrée en mode bootloader vs un chemin applicatif, et le protocole exact de transfert.
3. **Modèle dynamique de l'ISR `0x1e480` octet-par-octet** (extension émulateur, non destructif)
   → preuve exhaustive de la borne de position de remplissage (actuellement prouvée *statiquement*).
