#!/usr/bin/env python3
"""
Trouve le PIN par défaut qui déverrouille la LTMK d'un scooter.

Contexte : pour ce compte, Mi Cloud renvoie la clé avec encrypt_type==1 (clé
chiffrée par PIN) alors que le scooter signale isSetPincode==0 (aucun PIN
défini par l'utilisateur). L'app officielle utilise donc un PIN PAR DÉFAUT.
On ne peut pas savoir lequel hors-ligne (le résultat est une clé 32 octets,
aucune structure à vérifier), mais le scooter, lui, accepte (0x21) ou refuse
(0x22) la confirmation de login. Ce script essaie chaque PIN candidat en
tentant réellement le login BLE et affiche celui que le scooter accepte,
puis sauvegarde la bonne LTMK dans secrets/ltmk_<MAC>.hex.

Usage :
    python probes/ltmk_pin_bruteforce.py [MAC] [--pins 0,00,0000,...]

Nécessite : une session Mi Cloud valide (secrets/micloud_session.json) et le
scooter allumé, à portée, NON connecté à un téléphone. Lancez-le pendant que
le polling de la page principale est ARRÊTÉ (une seule connexion BLE à la fois).
"""
import argparse
import asyncio
import hashlib
import json
import os
import sys

_HERE = os.path.dirname(os.path.abspath(__file__))
_ROOT = os.path.dirname(_HERE)
for _p in (_ROOT, os.path.join(_ROOT, "core"), os.path.join(_ROOT, "webui")):
    if _p not in sys.path:
        sys.path.insert(0, _p)

from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes  # noqa: E402

import dreame_auth as da          # noqa: E402  (core/)
import micloud_ltmk as ml         # noqa: E402  (webui/)

# PIN par défaut usuels à essayer quand aucun PIN utilisateur n'est défini.
DEFAULT_PINS = ["", "0", "00", "000", "0000", "00000", "000000",
                "1234", "123456", "111111", "888888", "999999", "666666"]


def derive_ltmk(key_hex, pincode):
    """ltmk = AES-128-CBC-NoPad(key=MD5(pincode), iv=fixe, ct=key_hex) — cf. docs/BLE.md §4."""
    aes_key = hashlib.md5(pincode.encode("utf-8")).digest()
    dec = Cipher(algorithms.AES(aes_key), modes.CBC(ml.LTMK_ENCRYPT_IV)).decryptor()
    return dec.update(bytes.fromhex(key_hex)) + dec.finalize()


def fetch_encrypted_key(mac):
    """Récupère (key_hex, encrypt_type) depuis Mi Cloud pour le did associé au MAC."""
    c = ml.get_connector()
    if not c:
        raise SystemExit("[!] pas de session Mi Cloud valide — connectez-vous d'abord via le webui (🔑).")
    target = mac.upper()
    for d in ml.list_devices():
        if (d.get("mac") or "").upper() == target:
            did, country = d["did"], d["country"]
            break
    else:
        raise SystemExit(f"[!] aucun appareil du compte avec le MAC {target}.")
    url = c.get_api_url(country) + "/share/askbluetoothkey"
    resp = c.execute_api_call_encrypted(url, {"data": json.dumps({"type": "own", "did": str(did), "keyid": 0})})
    res = (resp or {}).get("result") or {}
    key_hex = res.get("key")
    if not key_hex:
        raise SystemExit(f"[!] le cloud n'a pas renvoyé de clé (code={resp.get('code') if resp else '?'}).")
    print(f"[i] did={did} country={country} encrypt_type={res.get('encrypt_type')} "
          f"isSetPincode(attendu 0 ici)")
    return key_hex, res.get("encrypt_type", 0)


async def try_login(mac, ltmk):
    """Un essai de login complet avec une LTMK. True=accepté (0x21), False=refusé (0x22/pas de réponse)."""
    t = da.Transport(mac)
    try:
        await t.connect()
        if not await t.a4_handshake():
            print("    [!] handshake A4 échoué"); return None
        import struct
        for s, b in await t.drain(1.0):
            if s == da.CH_LOGIN and len(b) >= 3 and b[2] == da.PKT_MNG:
                await t.write(da.CH_LOGIN, struct.pack("<HBB", 0, da.PKT_MNG_ACK, 0) + bytes([t.pkg_num, t.dmtu]))
        priv, dev_pub = await da.stage_a_pubkey_exchange(t)
        if not (dev_pub and len(dev_pub) >= 64):
            print("    [!] pas de pubkey appareil (Stage A)"); return None
        return await da.stage_b_confirm(t, priv, dev_pub, ltmk, crc_be=False)
    finally:
        await t.close()


async def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("mac", nargs="?", default="E8:4A:54:53:1D:E9")
    ap.add_argument("--pins", help="liste de PIN séparés par des virgules (sinon liste par défaut)")
    args = ap.parse_args()
    mac = args.mac.upper()
    pins = args.pins.split(",") if args.pins else DEFAULT_PINS

    key_hex, enc = fetch_encrypted_key(mac)
    if enc == 0:
        print("[i] encrypt_type==0 : la clé n'est pas chiffrée par PIN, aucun brute nécessaire.")
        pins = [""]  # derive() avec pin ignoré ; mais enc0 = clé brute
        ltmk = bytes.fromhex(key_hex)
        print("[*] test de la clé brute…")
        ok = await try_login(mac, ltmk)
        print("[=]", "LOGIN OK" if ok else "refusé")
        if ok:
            save(mac, ltmk)
        return

    print(f"[i] {len(pins)} PIN à essayer sur {mac}. Le scooter doit être allumé, à portée, non connecté.\n")
    for i, pin in enumerate(pins, 1):
        ltmk = derive_ltmk(key_hex, pin)
        print(f"[{i}/{len(pins)}] PIN={pin!r} → tentative de login BLE…")
        try:
            ok = await try_login(mac, ltmk)
        except Exception as e:
            print(f"    [!] erreur BLE : {type(e).__name__}: {e} (on réessaie le suivant)")
            await asyncio.sleep(2)
            continue
        if ok:
            print(f"\n✅ TROUVÉ ! Le scooter accepte le PIN {pin!r}.")
            save(mac, ltmk)
            return
        print("    refusé (0x22)")
        await asyncio.sleep(2)  # laisser le scooter se réinitialiser entre deux essais

    print("\n❌ Aucun PIN par défaut n'a marché. Un PIN de partage Bluetooth a peut-être été "
          "défini dans Mi Home — relancez avec --pins votre_pin, ou vérifiez l'app.")


def save(mac, ltmk):
    safe = mac.upper().replace(":", "")
    path = os.path.join(_ROOT, "secrets", f"ltmk_{safe}.hex")
    with open(path, "w", encoding="utf-8") as f:
        f.write(ltmk.hex())
    print(f"[*] LTMK correcte sauvegardée dans {os.path.relpath(path, _ROOT)} — le login du webui marchera maintenant.")


if __name__ == "__main__":
    asyncio.run(main())
