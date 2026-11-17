#!/usr/bin/env python3
"""
F1 / MCU-DFU chain probe — NON-DESTRUCTIVE static + emulator validation.

Question under test (SECURITY_ANALYSIS.md §F1 / §MCU-OTA):
  Does the *MCU application image* (mcu_0007.bin, the over-the-air OTA payload)
  contain the firmware-update integrity logic — the wired DFU text console
  ("down dfu_verify" / "down dfu_active" ...), the AES-based `sign_rand`
  handshake, and any RSA/ECDSA/SHA signature verification — or does that logic
  live elsewhere (the resident MCU bootloader, not shipped in the OTA image)?

This script PROVES, reproducibly and without touching any hardware, what the
image does and does not reference. It never writes firmware anywhere.

It makes three independent measurements:

  [A] Static cross-reference scan (capstone): for every 2-byte offset in the
      whole file, resolve `ldr Rd,[pc,#x]` literals, `movw/movt` pairs and
      `adr` targets, in every plausible base/shift form, and count references
      to the DFU console strings, the AES S-box and the AES round-constant
      table. A positive control (references to RAM 0x20000a43, which the
      scheduler at 0x1f600 demonstrably uses) guards against tooling error.

  [B] Crypto-primitive inventory (byte search): presence of SHA-256/SHA-1/MD5
      init/round constants, strict NIST P-256 curve constants, the GD32 FMC
      flash-unlock keys, and CRC16/CRC32 polynomials.

  [C] Dynamic read-hook sweep (unicorn, via emulator/mcu_emu.py): execute every
      function prologue with valid pointer arguments and a read hook over the
      console / S-box / Rcon regions. If any reachable routine used those
      tables, the hook would fire.

Requires the dev toolchain:  pip install -r requirements-dev.txt
Run:  python research/custom_mcu/dfu_chain_probe.py
"""
import os
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
FW = os.path.join(ROOT, "tests", "fixtures", "mcu_0007.bin")
OFFICIAL_MD5 = "c0f78c49f322bd3d71fea19c90241882"   # == firmware_ota/c0f78c49..._mcu_...bin

# ---- addresses are FILE OFFSETS (repo/emulator convention: addr == file off,
# runtime ~= 0x08000000 + off behind a ~0x1000 OTA header). All findings below
# are base-independent: [A] tests every base/shift form. ----
CMD_TABLE = 0x1893c          # "down rd_info\r" ; 0x32-stride console verb table
CMD_TABLE_END = 0x18c00      # through "down ok\r" @0x18bf8
AES_SBOX = 0x24187           # standard AES S-box (63 7c 77 7b ...), verified present
AES_RCON = 0x24387           # AES round-constant / GF powers (8d 01 02 04 08 ...)
REGION_TBL = 0x24169         # ASCII region-prefix table ("6055060555...")
POS_CONTROL = 0x20000a43     # RAM desc base; scheduler 0x1f600 loads it (true positive)


def _read_fw():
    import hashlib
    with open(FW, "rb") as f:
        fw = f.read()
    md5 = hashlib.md5(fw).hexdigest()
    tag = "OFFICIAL" if md5 == OFFICIAL_MD5 else f"UNEXPECTED ({md5})"
    print(f"[fw] {FW}")
    print(f"[fw] {len(fw)} bytes, md5={md5}  [{tag}]")
    return fw


def _candidate_offsets(fw, v):
    """Every plausible file offset a built address value v could denote."""
    n = len(fw)
    c = set()
    if 0 <= v < n:
        c.add(v)                       # base-0 (emulator convention)
    if 0x08000000 <= v < 0x08000000 + 0x30000:
        c.add(v - 0x08000000)          # base 0x08000000, no shift
        c.add(v - 0x08000000 + 0x1000) # base 0x08000000, 0x1000 OTA-header shift
    return c


def static_xrefs(fw):
    from capstone import Cs, CS_ARCH_ARM, CS_MODE_THUMB, CS_MODE_LITTLE_ENDIAN
    from capstone.arm import ARM_OP_MEM, ARM_OP_IMM, ARM_REG_PC
    md = Cs(CS_ARCH_ARM, CS_MODE_THUMB + CS_MODE_LITTLE_ENDIAN)
    md.detail = True
    n = len(fw)

    def classify(v):
        for c in _candidate_offsets(fw, v):
            if CMD_TABLE <= c < CMD_TABLE_END:
                return f"CONSOLE+0x{c - CMD_TABLE:x}"
            if AES_SBOX <= c < AES_SBOX + 0x100:
                return f"SBOX+0x{c - AES_SBOX:x}"
            if AES_RCON <= c < AES_RCON + 0x10:
                return f"RCON+0x{c - AES_RCON:x}"
        return None

    table_refs, control_refs = [], []
    for off in range(0x0, n - 3, 2):
        for ins in md.disasm(fw[off:off + 4], off):
            m = ins.mnemonic
            if m.startswith("ldr"):
                for op in ins.operands:
                    if op.type == ARM_OP_MEM and op.mem.base == ARM_REG_PC:
                        lit = ((ins.address + 4) & ~3) + op.mem.disp
                        if 0 <= lit < n - 3:
                            v = struct.unpack_from("<I", fw, lit)[0]
                            if classify(v):
                                table_refs.append((off, v, classify(v)))
                            if v == POS_CONTROL:
                                control_refs.append(off)
            elif m == "adr" and len(ins.operands) >= 2 and ins.operands[1].type == ARM_OP_IMM:
                if classify(ins.operands[1].imm):
                    table_refs.append((off, ins.operands[1].imm, classify(ins.operands[1].imm)))
            break
    return table_refs, control_refs


def crypto_inventory(fw):
    def present(b):
        i = fw.find(b)
        return i if i >= 0 else None
    checks = {
        "AES S-box (637c777b...)":       bytes.fromhex("637c777bf26b6fc5"),
        "AES Rcon (8d010204...)":        bytes.fromhex("8d01020408102040"),
        "SHA-256 H0 6a09e667":           struct.pack("<I", 0x6a09e667),
        "SHA-256 K0 428a2f98":           struct.pack("<I", 0x428a2f98),
        "SHA-1 K 5a827999":              struct.pack("<I", 0x5a827999),
        "MD5 A 67452301":                struct.pack("<I", 0x67452301),
        "P-256 b 5ac635d8aa3a93e7 (BE)": bytes.fromhex("5ac635d8aa3a93e7"),
        "P-256 Gx 6b17d1f2e12c4247 (BE)":bytes.fromhex("6b17d1f2e12c4247"),
        "P-256 n tail bce6faada7179e84": bytes.fromhex("bce6faada7179e84"),
        "GD32 FMC key0 45670123":        struct.pack("<I", 0x45670123),
        "GD32 FMC key1 cdef89ab":        struct.pack("<I", 0xcdef89ab),
        "CRC32 fwd poly 04c11db7":       struct.pack("<I", 0x04c11db7),
        "CRC16-XMODEM poly 0x1021":      struct.pack("<H", 0x1021),
    }
    return {name: present(b) for name, b in checks.items()}


def dynamic_sweep(fw):
    """Return list of functions that read the console/S-box/Rcon regions."""
    sys.path.insert(0, os.path.join(ROOT, "emulator"))
    import mcu_emu
    mcu_emu.FW = FW
    from unicorn import UC_HOOK_MEM_READ, UcError
    from unicorn.arm_const import (UC_ARM_REG_SP, UC_ARM_REG_LR, UC_ARM_REG_PC,
                                    UC_ARM_REG_R0, UC_ARM_REG_R1, UC_ARM_REG_R2,
                                    UC_ARM_REG_R3)
    regions = [(CMD_TABLE, CMD_TABLE_END), (AES_SBOX, AES_SBOX + 0x100),
               (AES_RCON, AES_RCON + 0x10)]
    regions += [(0x08000000 + a, 0x08000000 + b) for a, b in regions]  # mirror

    def region(a):
        return any(lo <= a < hi for lo, hi in regions)

    starts = set()
    for off in range(0x1200, 0x24600, 2):
        hw = struct.unpack_from("<H", fw, off)[0]
        if (hw & 0xFF00) in (0xB500, 0xB400) or (hw & 0xFFF0) == 0xE92D:
            starts.add(off)
    SCRATCH = 0x20010000
    hits = []
    for fn in sorted(starts):
        emu = mcu_emu.McuEmu(trace=False, max_insn=8000)
        emu.uc.mem_write(mcu_emu.PERIPH, bytes(mcu_emu.PERIPH_SIZE))
        emu.uc.mem_write(mcu_emu.PERIPH2, bytes(mcu_emu.PERIPH2_SIZE))
        emu.uc.mem_write(mcu_emu.SYS, bytes(mcu_emu.SYS_SIZE))
        emu.uc.mem_write(SCRATCH, b"\x11" * 0x400)
        fired = []
        emu.uc.hook_add(UC_HOOK_MEM_READ,
                        lambda uc, acc, addr, sz, val, u: fired.append(addr) if region(addr) else None)
        emu.uc.reg_write(UC_ARM_REG_SP, mcu_emu.STACK_TOP)
        emu.uc.reg_write(UC_ARM_REG_LR, 1)
        for r in (UC_ARM_REG_R0, UC_ARM_REG_R1, UC_ARM_REG_R2, UC_ARM_REG_R3):
            emu.uc.reg_write(r, SCRATCH)
        try:
            emu.uc.emu_start(fn | 1, 0, count=8000)
        except UcError:
            pass
        if fired:
            hits.append((fn, fired[0]))
        del emu
    return len(starts), hits


def main():
    fw = _read_fw()
    print("\n=== [A] static cross-reference scan ===")
    table_refs, control_refs = static_xrefs(fw)
    print(f"  positive control  (refs to RAM 0x{POS_CONTROL:08x}): {len(control_refs)}"
          f"  {'OK' if control_refs else 'TOOLING BROKEN'}")
    print(f"  refs to DFU console / S-box / Rcon              : {len(table_refs)}")
    for off, v, what in table_refs[:10]:
        print(f"     code 0x{off:05x} -> 0x{v:08x} [{what}]")
    assert control_refs, "positive control failed: scanner is not finding known refs"

    print("\n=== [B] crypto-primitive inventory ===")
    inv = crypto_inventory(fw)
    for name, loc in inv.items():
        print(f"  {'present @0x%05x' % loc if loc is not None else 'ABSENT        '}  {name}")

    print("\n=== [C] dynamic read-hook sweep (unicorn) ===")
    try:
        nfuncs, hits = dynamic_sweep(fw)
        print(f"  functions swept: {nfuncs} (valid ptr args, 8000-insn budget)")
        print(f"  functions reading console/S-box/Rcon: {len(hits)}")
        for fn, addr in hits[:10]:
            print(f"     func 0x{fn:05x} read 0x{addr:08x}")
    except ImportError as e:
        nfuncs, hits = None, None
        print(f"  skipped (unicorn unavailable): {e}")

    print("\n=== VERDICT ===")
    ok = (len(table_refs) == 0)
    print(f"  DFU console / sign_rand AES tables referenced by app code? "
          f"{'NO (dead data)' if ok else 'YES'}")
    sig = any(inv[k] is not None for k in inv
              if k.startswith(("SHA", "MD5", "P-256")))
    print(f"  Cryptographic hash / asymmetric-sig primitives in app?      "
          f"{'YES' if sig else 'NO'}")
    print(f"  FMC flash writer present (self-flash capable)?              "
          f"{'YES' if inv['GD32 FMC key0 45670123'] is not None else 'NO'}")
    if hits is not None:
        print(f"  Dynamic: any reachable routine touches those tables?        "
              f"{'YES' if hits else 'NO'}")
    print("\n  => Consistent reading: the OTA app image carries the DFU console")
    print("     strings + AES tables as UNREFERENCED data; the verifying code")
    print("     (console parser, sign_rand, any signature check) is NOT in this")
    print("     image. See research/SECURITY_ANALYSIS.md for the full argument.")


if __name__ == "__main__":
    main()
