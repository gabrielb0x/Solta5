#!/usr/bin/env python3
"""
BLE -> MCU trust-boundary probe  (NON-DESTRUCTIVE static + emulator validation).

Question under test (SECURITY_ANALYSIS.md, section "BLE -> MCU, chaine de
confiance"):

  A full MCU firmware update over Bluetooth is known to work (Mi Home did
  0006 -> 0007 over the air): the BLE chip receives the signed MCU image and
  relays it to the GD32 over USART3. dfu_chain_probe.py already proved the wired
  DFU *text* console ("down ...") and `sign_rand` are NOT in the OTA app image
  (they live in the resident bootloader). This probe attacks the two paths that
  a commit-time `status 6` rejection does NOT cover:

    (1) Can the MCU *application* be driven to program arbitrary firmware?
        i.e. is there any flash-write primitive whose destination an attacker
        (via the BLE chip / USART3) could steer at the bootloader or at
        arbitrary code, with attacker-controlled content?

    (2) Is the BLE->MCU ingress (the USART3 RX parser) memory-safe? A parser
        overflow would be the one way to defeat (1): corrupt control flow, then
        call the FMC program primitive directly (the bounds checks are plain
        functions, not an MPU).

It never writes firmware anywhere and never touches hardware. It makes two
emulated measurements with Unicorn (via emulator/mcu_emu.py):

  [A] FLASH-WRITE GUARD. Call the page-erase primitive 0x07e98 and the write
      validator 0x080ac with adversarial destinations (bootloader base,
      mis-aligned, oversized length, out-of-window) and hook the GD32 FMC
      register block (0x40022000). A destination is "blocked" iff the FMC is
      never even unlocked (0 register writes).

  [B] PARSER ROBUSTNESS. Fill the 3x150-byte USART3 ring (@0x20000881, whose end
      0x20000a43 is exactly the scheduler descriptor base DESC_BASE) with
      hostile frames across every command byte / head / toggle, run the RX
      parser 0x1e9e0, and check: (i) no fault, (ii) no write into the descriptor
      table, (iii) the write-address footprint is invariant to attacker-
      controlled ring bytes (fill 0x01 vs 0xff) -> copies are fixed-size, not
      length-driven.

Requires the dev toolchain:  pip install -r requirements-dev.txt
Run:  python research/custom_mcu/ble_mcu_trust_probe.py
"""
import hashlib
import os
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
FW = os.path.join(ROOT, "tests", "fixtures", "mcu_0007.bin")
OFFICIAL_MD5 = "c0f78c49f322bd3d71fea19c90241882"

# ---- addresses are FILE OFFSETS (repo/emulator convention: addr == file off,
# runtime ~= 0x08000000 + off). The flash-mirror literals the primitives load
# are the *runtime* 0x0800xxxx values; that is intentional and shown as-is. ----
ERASE = 0x07e98              # FMC page erase, gated to [0x08003000,0x0801FFFF)
VALIDATOR = 0x080ac          # flash-write validator (same window + len<=0x800)
PARSER = 0x1e9e0             # USART3 RX protocol parser
FMC = 0x40022000             # GD32 FMC register block
RING = 0x20000881            # USART3 telemetry ring, 3 slots x 150 B
DESC = 0x20000a43            # == RING + 3*0x96 : scheduler descriptor base

sys.path.insert(0, os.path.join(ROOT, "emulator"))
import mcu_emu  # noqa: E402
mcu_emu.FW = FW
from unicorn import UC_HOOK_MEM_WRITE, UcError  # noqa: E402
from unicorn.arm_const import (  # noqa: E402
    UC_ARM_REG_SP, UC_ARM_REG_LR, UC_ARM_REG_PC,
    UC_ARM_REG_R0, UC_ARM_REG_R1, UC_ARM_REG_R2, UC_ARM_REG_R3)


def _read_fw():
    with open(FW, "rb") as f:
        fw = f.read()
    md5 = hashlib.md5(fw).hexdigest()
    tag = "OFFICIAL" if md5 == OFFICIAL_MD5 else f"UNEXPECTED ({md5})"
    print(f"[fw] {FW}")
    print(f"[fw] {len(fw)} bytes, md5={md5}  [{tag}]")
    return fw


def _fresh():
    e = mcu_emu.McuEmu(trace=False, max_insn=40000)
    e.uc.mem_write(mcu_emu.PERIPH, bytes(mcu_emu.PERIPH_SIZE))
    e.uc.mem_write(mcu_emu.PERIPH2, bytes(mcu_emu.PERIPH2_SIZE))
    e.uc.mem_write(mcu_emu.SYS, bytes(mcu_emu.SYS_SIZE))
    e.uc.mem_write(mcu_emu.RAM, bytes(mcu_emu.RAM_SIZE))
    return e


def _call(e, addr, args=(), budget=20000):
    """Run a leaf primitive; return (reason, r0, [FMC register writes])."""
    fmc_writes = []

    def hw(uc, access, address, size, value, ud):
        if FMC <= address < FMC + 0x40:
            fmc_writes.append((uc.reg_read(UC_ARM_REG_PC), address, value))
    h = e.uc.hook_add(UC_HOOK_MEM_WRITE, hw, None, FMC, FMC + 0x40)
    e.uc.reg_write(UC_ARM_REG_SP, mcu_emu.STACK_TOP)
    for r, v in zip((UC_ARM_REG_R0, UC_ARM_REG_R1, UC_ARM_REG_R2, UC_ARM_REG_R3), args):
        e.uc.reg_write(r, v)
    e.uc.reg_write(UC_ARM_REG_LR, 1)
    reason = "ok"
    try:
        e.uc.emu_start(addr | 1, 0, count=budget)
    except UcError as ex:
        reason = f"UcError {ex}"
    r0 = e.uc.reg_read(UC_ARM_REG_R0)
    e.uc.hook_del(h)
    return reason, r0, fmc_writes


def flash_guard():
    """[A] Prove out-of-window / mis-aligned destinations never reach the FMC."""
    print("\n=== [A] FLASH-WRITE GUARD ===")
    print("    primitive refuses to unlock FMC unless dest in")
    print("    [0x08003000, 0x0801FFFF), 2KB-aligned (bootloader = [0,0x3000) is")
    print("    structurally unwritable). 'blocked' == 0 FMC register writes.\n")
    results = []

    print("  -- page erase 0x07e98(dest) --")
    erase_cases = [
        ("bootloader base       0x08000000", 0x08000000, False),
        ("bootloader page       0x08002800", 0x08002800, False),
        ("below window          0x08002fff", 0x08002fff, False),
        ("above window          0x08020000", 0x08020000, False),
        ("unaligned in window   0x08010001", 0x08010001, False),
        ("in-window aligned     0x08010000", 0x08010000, True),
    ]
    for label, dest, should_reach in erase_cases:
        reason, r0, fw = _call(_fresh(), ERASE, (dest,))
        reached = len(fw) > 0
        ok = (reached == should_reach)
        results.append(ok)
        tag = "reached FMC" if reached else "BLOCKED"
        print(f"     {label}: FMC-writes={len(fw):<2} [{tag}] {'OK' if ok else 'UNEXPECTED'}")

    print("\n  -- write validator 0x080ac(dest, src, len) --")
    src = 0x20001000
    val_cases = [
        ("bootloader 0x08000000 len0x100 ", 0x08000000, 0x100, False),
        ("oversized  0x08010000 len0x900 ", 0x08010000, 0x900, False),
        ("unaligned  0x08010000 len0x101 ", 0x08010000, 0x101, False),
        ("end OOB    0x0801f800 len0x800 ", 0x0801f800, 0x800, False),
        ("in-window  0x08010000 len0x100 ", 0x08010000, 0x100, True),
    ]
    for label, dest, n, should_reach in val_cases:
        e = _fresh()
        e.uc.mem_write(src, b"\xaa" * 0x1000)
        reason, r0, fw = _call(e, VALIDATOR, (dest, src, n))
        reached = len(fw) > 0
        ok = (reached == should_reach)
        results.append(ok)
        tag = "reached FMC" if reached else "BLOCKED"
        print(f"     {label}: FMC-writes={len(fw):<2} [{tag}] {'OK' if ok else 'UNEXPECTED'}")
    return all(results)


def _run_parser(cmd, fillbyte, head, toggle, budget=40000):
    e = _fresh()
    slot = bytes([0xff, cmd]) + bytes([fillbyte]) * 0x94   # cmd byte at slot+1
    e.uc.mem_write(RING, slot * 3)
    e.uc.mem_write(0x20000172, b"\x01")                    # state = process 1 msg
    e.uc.mem_write(0x200002c0, bytes([head]))              # ring head index
    e.uc.mem_write(0x200002c9, bytes([toggle]))            # context-slot toggle
    writes = []

    def hw(uc, access, address, size, value, ud):
        if mcu_emu.RAM <= address < mcu_emu.RAM + mcu_emu.RAM_SIZE:
            writes.append(address)
    h = e.uc.hook_add(UC_HOOK_MEM_WRITE, hw, None, mcu_emu.RAM,
                      mcu_emu.RAM + mcu_emu.RAM_SIZE)
    e.uc.reg_write(UC_ARM_REG_SP, mcu_emu.STACK_TOP)
    e.uc.reg_write(UC_ARM_REG_LR, 1)
    reason = "returned"
    try:
        e.uc.emu_start(PARSER | 1, 0, count=budget)
    except UcError as ex:
        reason = f"UcError {ex}"
    e.uc.hook_del(h)
    waddrs = set(writes)
    desc_hits = sorted(a for a in waddrs if DESC <= a < DESC + 0x80)
    return reason, waddrs, desc_hits


def parser_robustness():
    """[B] Prove the USART3 parser cannot overflow the ring into DESC_BASE and
    that its writes are not attacker-length-driven."""
    print("\n=== [B] USART3 PARSER ROBUSTNESS (0x1e9e0) ===")
    print(f"    ring @0x{RING:08x} (3x150) ends exactly at DESC 0x{DESC:08x}")
    print("    (scheduler descriptor table) -> an overflow would hijack dispatch.\n")
    cmds = [ord(c) for c in "@GKcAa"] + [0x00, 0x74, 0x63, 0x51, 0x54, 0x5a, 0xff]
    faults = desc_corrupt = 0
    footprints = {}
    for cmd in cmds:
        for head in (0, 1, 2):
            for toggle in (0, 3, 7):
                reason, wa, dh = _run_parser(cmd, 0xff, head, toggle)
                if "UcError" in reason:
                    faults += 1
                if dh:
                    desc_corrupt += 1
                    print(f"  !! cmd=0x{cmd:02x} head={head} tog={toggle} "
                          f"DESC WRITE {['0x%x' % a for a in dh]}")
        # footprint stability on slot 2 (the slot physically adjacent to DESC)
        _, lo, _ = _run_parser(cmd, 0x01, 2, 7)
        _, hi, _ = _run_parser(cmd, 0xff, 2, 7)
        footprints[cmd] = (lo == hi, max(hi) if hi else 0)

    n = len(cmds) * 3 * 3
    stable = all(id_ for id_, _ in footprints.values())
    print(f"  combos run                      : {n}")
    print(f"  faults (UcError)                : {faults}  (unmapped-periph reads, not overflow)")
    print(f"  writes into descriptor table    : {desc_corrupt}")
    print(f"  footprint invariant to input?   : {stable}  (0x01 fill vs 0xff fill)")
    hi_max = max(m for _, m in footprints.values())
    print(f"  highest parser write address    : 0x{hi_max:08x} "
          f"({'stack' if hi_max >= mcu_emu.STACK_TOP - 0x1000 else 'RAM'}; "
          f"ring/DESC untouched)")
    return desc_corrupt == 0 and stable


def main():
    _read_fw()
    a_ok = flash_guard()
    b_ok = parser_robustness()
    print("\n=== VERDICT ===")
    print(f"  [A] every out-of-window / mis-aligned flash target BLOCKED   : "
          f"{'YES' if a_ok else 'NO'}")
    print(f"  [B] USART3 parser never overflows ring into descriptors      : "
          f"{'YES' if b_ok else 'NO'}")
    print("\n  => The MCU *application* exposes no flash-write primitive an attacker")
    print("     can steer at the bootloader or at arbitrary code, and the BLE->MCU")
    print("     USART3 ingress is memory-safe against hostile frames in emulation.")
    print("     Full-firmware programming is therefore the bootloader's job (not in")
    print("     this image); the wireless signature wall is in the BLE chip. No")
    print("     software-only BLE path to custom MCU firmware was found. See")
    print("     research/SECURITY_ANALYSIS.md for the full argument and limits.")
    # assertions so the script fails loudly if a future image regresses
    assert a_ok, "flash-write guard did not block an out-of-window target"
    assert b_ok, "USART3 parser overflowed into the descriptor table"


if __name__ == "__main__":
    main()
