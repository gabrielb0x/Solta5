# What can actually be modified on the Scooter 5 Pro from the app

A focused audit for the companion app, drawn from the existing research
(`REPORT.md` §2, §34.2, §45, §69, §71). Short answer: **the app already exposes
every setting the scooter accepts over BLE.** The only genuinely hidden write is
riding mode "X", and raising the speed cap needs a firmware/NVM write.

## Writable spec properties (siid.piid)

The MIoT cloud spec (`urn:miot-spec-v2:device:scooter:0000A077:xiaomi-5pro:1`)
has **only** device-information — no telemetry or settings (REPORT §2). Everything
useful lives in the vendor spec the Mi Home plugin speaks over the FE95 session
channel (GET op=2 / SET op=0). The writable set was recovered by parsing every
`setPropertys` call in the plugin, and the key ones were re-verified live (§45.3):

| Property | What | In app |
|---|---|---|
| 1.1 RIDING_MODE | P / D / S (and the hidden X — see below) | ✅ Home |
| 2.2 IS_LOCKED | lock / unlock | ✅ |
| 2.3 CRUISE_IS_ON | cruise control | ✅ |
| 2.4 TAIL_LIGHT | rear light | ✅ |
| 2.5 ENERGY_RECOVERY | regen weak/mid/strong | ✅ |
| 2.12 AUTO_LIGHT | auto headlight | ✅ |
| 2.13 TCS | traction control | ✅ |
| 2.14 INTELLIGENT_DOWNHILL | smart downhill | ✅ |
| 2.15 HILL_PARKING | hill hold | ✅ |
| 2.16 ATMOSPHERE_LIGHT | ambient light off/on/active | ✅ |
| 2.17 BLUETOOTH_SEARCH | BT findable | ✅ |
| 3.5 MILEAGE_UNIT | km / mi | ✅ |

**All 12 are already in the UI.** There is no standard setting left to add.

## Dead ends (confirmed by the live sweep, §45.1)

- **Service 5 (5.1–5.34)** — every property returns `0xf05d/0xf05f` (unsupported
  on this firmware). Defined in the plugin spec, inert on the device.
- **3.9, 4.6, 4.9, 4.10** — also error on this firmware (ride-records blob,
  factory reset, find-scooter). The app shows these as unavailable when they error.
- Properties the plugin never writes (2.10 ASR, 2.11, 2.18 fake-shutdown, 3.4
  lock-alarm, 3.7 tyre) are read-only in practice; writing them is unverified and
  risky, so the app leaves them read-only. The developer explorer can *read* them.

## Riding mode X (4) — CONFIRMED on-device, ~10 km/h cap

`1.1 RIDING_MODE` values: `11`=P(walk), `2`=D, `3`=S, **`4`=X**. The research had
only ever observed `{2, 3, 0x0B}` on this scooter (§34.2) and X was unconfirmed —
but the **owner tested it: mode 4 is accepted and caps the scooter at ~10 km/h**
(it is a limited mode, not a performance one). As of v1.6.0 X is a first-class
selectable speed mode (P / D / S / X) and all four are in `Catalog.writable["1.1"]`.

## Kick-start speed & acceleration — NOT over BLE (motor controller / NVM)

Requested: lower the kick-to-start speed (ideally < 5 km/h) and a stronger
acceleration. Neither is a MIoT property — there is no siid.piid for them. They
live in the MCU's motor control:
- **Acceleration / power** = the current-reference `u16[RAM+0x224]`, driven by the
  throttle PID inside the MCU (REPORT §73.14/§73.15). Written by the MCU's own
  upstream, not by the phone.
- **Speed targets per mode / kick-start threshold** = MCU constants + NVM
  calibration (REPORT §69/§71). The speed cap is `u16@0x326` (§71.5).

Changing these needs **patched MCU firmware**, and there is **no wireless path**:
- The MCU OTA is **Mijia/RSA-signed**. A patched image is **rejected by
  `switchFirmware` (status 6, observed)** — `docs/DFU.md` §2: *"Патч невозможен —
  образ подписан"*. So `ble_flash_patched.py` cannot actually land a patched image;
  the BLE OTA only accepts official signed firmware. (`patched_mi5pro_firmware.bin`
  was a patch experiment; the signature wall blocks the commit.)
- Unsigned/raw images can only be written over **SWD (wired ST-Link)** on the GD32
  MCU's debug pins — *"Даунгрейд через DFU невозможен — только SWD"* (`docs/DFU.md`).
  That means physically opening the scooter.
- The GD32 very likely has **RDP (readout protection) enabled** (it was on the
  4 Pro). If so, an SWD write needs an unlock that **mass-erases the flash**, and
  RDP also blocks dumping the raw image — so no clean base to patch and no restore.
  Likely a hard wall, with irrecoverable brick risk.

**Bottom line: speed cap / acceleration / kick-start are NOT reachable over BLE or
from the Pi at all.** They require physical SWD hardware work that RDP probably
blocks. The BLE/app surface is the real ceiling.

## Other reachable surfaces now used by the app (v1.5.0)

Beyond the writable spec props, these are reachable over BLE and are now wired up:

- **Info channel `0x001c`** (no login, REPORT §7 / BLE.md §7): opcode `1`=MCU fw,
  `3`=chip `RTL8762C`, `0`=proto. Plus `0x0004` read = BLE fw plaintext. → shown as
  Hardware info.
- **Change-pushes on `0x001b`** (BLE.md §6, spec_listen.py): 20 subscribable props
  (`1.1 1.2 1.4 1.5 1.6 1.7 1.8 1.9 2.1 2.7 2.13 2.14 2.15 2.16 2.17 2.18 3.1 3.2
  3.4 3.10`), pushed on change. → opt-in "Live updates" applies them between polls.
- **`2.11` range algorithm** — readable, was never read before. Now shown.
- **`4.6` restore settings** — write-only (GET returns `0xf05f`), `SET BOOL=1`
  resets user settings only (not fw/ltmk). → Developer "Restore scooter settings".
- **ACTION op=5** — framing supported (REPORT §20.4); no scooter action (aiid) is
  confirmed on this model, so it's exposed only in the raw explorer.
- Experimental writes to read-only-in-practice props (`2.10` ASR, `2.18` fake
  shutdown, `3.4` lock alarm) — in the Developer screen, each reports accept/refuse.

## NOT reachable from the app (firmware boundary)

Raw MCU telemetry — per-phase currents, FOC loop, the speed-limit PID at `0x1d078`
(REPORT §35.3, §69–§72) — lives on the controller and is read by the BLE chip over
USART3; the phone only sees the MIoT properties the chip chooses to expose. There is
no universal MCU dispatcher over BLE (§35.3). So no extra live telemetry beyond the
spec props, and no speed-cap change without an NVM write.

## Speed cap — why "35 km/h" is not a toggle (REPORT §71.4/§71.5)

The limit is the discrete RIDING_MODE, not a number. The firmware's built-in
ceiling is ~25 km/h (target const 522; sport clamps to `u16@0x326 ≤ 522`). Going
higher means writing the NVM calibration word — a firmware/NVM write, which this
project does not do. So the speed cap stays off the table by design.
