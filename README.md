# Solta5 — Xiaomi Scooter 5 Pro companion app & toolkit

A native iOS companion app plus a research/tooling toolkit for the
`xiaomi.scooter.5pro` electric scooter (MAC `2C:19:5C:DE:DE:88`): BLE protocol
reverse engineering, telemetry over the Mi Home spec, firmware tooling, a local
web interface, and the **Solta5** iOS app.

> Personal-device project: for use with a scooter you own. Everything runs
> locally — your Xiaomi credentials and the scooter login key never leave your
> devices.

The scooter has two "brains":

- **BLE chip (Realtek RTL8762C)** — GATT service `FE95`, Mijia security-chip
  login, Mi Home spec layer (siid/piid);
- **MCU (GD32, Cortex-M4F)** — BLDC motor/battery controller; talks to the BLE
  chip over UART @19200.

---

## 📱 Solta5 iOS app (full Liquid Glass)

A native SwiftUI app (iOS 26, Liquid Glass design) that, once signed in to your
Xiaomi account and connected to the scooter, **shows everything** and offers the
safe controls.

- **Sign in** to your Xiaomi account by **password** or **QR code**. Password
  sign-in handles Xiaomi's captcha and identity check by **SMS or email**
  (whichever the account uses), with Xiaomi's own verification page as a fallback.
  It fetches your scooter list and the per-scooter login key (LTMK) from Mi Cloud.
- **Connect** over Bluetooth with the real security-chip login (ECDH P-256 +
  HKDF-SHA256 + AES-CCM), ported from the proven reference and unit-tested
  against canonical vectors. Your scooter is recognised by the MAC in its
  MiBeacon advertisement; the app connects automatically when it is switched on
  nearby and reconnects if the link drops.
- **Native Liquid Glass tab bar** (Home · Scooter · Trips · Settings) that
  shrinks while you scroll, with the scooter's live status — battery, range and a
  cruise-control button — riding above it on every tab.
- **Home**: battery percentage reported by the scooter, range, cruise control,
  riding mode, tail light and lock. The live dashboard shows speed, DC battery
  power, voltage and current. When the scooter is off, it shows the last known
  battery, range and odometer.
- **Scooter**: every safe setting as a real switch or picker — energy recovery,
  traction control, smart downhill, hill parking, tail light, automatic
  headlight, units… — plus battery health (cycles, temperature, energy
  delivered), firmware, dates, tyre reminder and an "All values" list.
- **Trips**: the current ride, odometer and totals, and the scooter's ride log —
  kept on the iPhone so it's readable with the scooter off.
- **Cruise control** setting to **turn it on automatically every time the phone
  connects**; lock asks for confirmation, unlock asks for the optional PIN.
- **Black & white** design on a true-black background, with **Liquid Glass
  switches** for every on/off setting.
- **Appearance & Display**: choose your accent, backdrop, glass material,
  battery gauge, speed precision, visible dashboard metrics and tab bar
  behavior. Changes preview immediately and are saved on the phone.
- **Ride mode**: full-screen speed with priority Bluetooth reads, live battery
  power, estimated motor heating, hold-to-lock, and a screen that stays awake.
- **Developer options** (opt-in): a read-only raw-property explorer and an
  experimental "mode X / performance" write. See
  [`research/MODIFIABLE_OPTIONS.md`](research/MODIFIABLE_OPTIONS.md) for what the
  scooter actually lets you change.

The app does **not** flash firmware — that stays in the Python tooling / web UI
below.

#### Live measurements on Scooter 5 Pro

Solta5 keeps one encrypted property request in flight and starts the next due
read as soon as the channel is available. Charge, speed, power, current and
voltage take priority over settings and ride logs. Unsolicited property reports
update the display and postpone redundant reads. The dashboard marks readings
as delayed after about three seconds without a valid sample.

With BLE `2.7.0_0015`, an encrypted GET can use one 21-byte request when the
negotiated write size allows it. The app returns to the fragmented request path
when needed. The device services its spec transport roughly every 20 ms and
updates the BLE property cache roughly every 200 ms. The speed shown is the
firmware's distance-over-time average, which updates on its own cadence.

On firmware `2.7.0_0015.0007`, charge is property `1.2` in whole percent.
Voltage `1.4`, signed current `1.5` and power magnitude `1.6` are reported in
hundredths of V, A and W. The firmware serializer copies those values from its
cache. Pack power uses the reported magnitude and infers direction when nearby
current and voltage readings agree. The heat estimate uses pack current as a
proxy, adds speed-dependent motor losses and models cooling over time. It shows
a relative temperature rise from the start of continuous measurements. The
model constants are uncalibrated.

### Install

Each `v*` tag builds an **unsigned IPA** in GitHub Actions and attaches it to a
GitHub Release. Download it from the repo's Releases page and sideload with
**AltStore**, **SideStore** or **Sideloadly**.

### Build it yourself

The app builds on macOS (Xcode 26). The project is generated with
[XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
brew install xcodegen
xcodegen generate            # creates Solta5.xcodeproj from project.yml
open Solta5.xcodeproj         # build the "Solta5" scheme

# Core logic is a Swift package with unit tests (crypto/protocol vectors):
cd Packages/Solta5Core && swift test
```

---

## Project structure

| Directory | Purpose |
|---|---|
| `App/` | The Solta5 iOS app (SwiftUI, CoreBluetooth, Liquid Glass) |
| `Packages/Solta5Core/` | Swift package: BLE channel protocol, crypto, Mi Home spec, property catalog, Mi Cloud client — with unit tests |
| `core/` | Python protocol core: BLE transport, security-chip login (`dreame_auth.py`), BLE-DFU flasher (`dreame_flasher.py`) |
| `webui/` | Local web interface (Flask, 127.0.0.1): dashboard, control, flashing |
| `mobile/` | Web Bluetooth PWA (the app's predecessor) |
| `probes/` | Research probes (BLE, read-only): spec read/push, telemetry, MCU gates |
| `tools/` | CLI utilities: UART (logger, baud scan, MCU flasher), firmware download from Mi Cloud |
| `emulator/` | Software model of the scooter — run the real tools without hardware |
| `tests/` | Python test suite (pytest) |
| `docs/` | `BLE.md`, `MCU.md`, `DFU.md` |
| `research/` | Static reverse engineering of the firmware images |

Data kept out of git (`.gitignore`): `secrets/` (keys/sessions), `firmware_ota/`
(firmware images), `logs/`, `plugins/`, and working artifacts.

---

## Python toolkit (Linux / macOS / Windows)

Python 3.11+. Cross-platform: serial-port tools auto-detect the adapter when
`--port` is omitted (`/dev/ttyUSB*`, `/dev/ttyACM*`, `/dev/tty.*` or `COM*`).

```bash
pip install -r requirements-dev.txt   # deps (incl. pyserial) + pytest/ruff
```

Secrets live in `secrets/` (gitignored):

| File | Purpose |
|---|---|
| `ltmk.hex` / `ltmk_<MAC>.hex` | LTMK — the login key of a specific scooter |
| `scooters.json` | Scooter profiles (name + MAC) for the web interface |
| `micloud_session.json` | Mi Cloud session (QR login) |

For a new scooter, the LTMK is obtained via Mi Cloud — the "My scooters" page in
the web interface (`webui/micloud_ltmk.py`), the same way the iOS app does it.

### Web interface

```bash
python webui/app.py        # http://127.0.0.1:8321  (localhost only)
```

### Telemetry (BLE, read-only)

```bash
python probes/spec_read.py               # quick property read
python tools/dump_telemetry.py           # full dump to a table
python probes/spec_listen.py --secs 120  # listen for pushes (throttle/lights/motion)
```

### Firmware

```bash
# BLE chip over the air (channel FE95/0x0018):
python core/dreame_flasher.py ble firmware_ota/…_upd_xiaomi.scooter.5pro_v2.7.0_0015.bin

# MCU over the air:
python core/dreame_flasher.py mcu firmware_ota/…_mcu_xiaomi.scooter.5pro_v0007.bin

# MCU over wire (USB-TTL, 19200, bw-flasher protocol); omit --port to auto-detect:
python tools/mcu_uart_flash.py --fw firmware_ota/…_mcu_…_v0007.bin --md5 <md5>
```

⚠️ `switchFirmware` is irreversible (bricking risk) — the flasher sends it only
with the `--commit` flag; without the flag it uploads fragments but does not
switch.

### Emulator and tests (no hardware)

```bash
python emulator/run_emulator.py   # real core against the software model
pytest                            # test suite (incl. full flashing cycle on the emulator)
ruff check .                      # linter (E9+F)
```

---

## Continuous integration

`.github/workflows/build.yml` runs on every push:

1. **Core tests** — `swift test` on `Packages/Solta5Core` (crypto/protocol vectors).
2. **Build iOS app** — XcodeGen + unsigned `xcodebuild`, repackaged into an IPA.
3. **Release** — on a `v*` tag, publishes a GitHub Release with the IPA attached.
