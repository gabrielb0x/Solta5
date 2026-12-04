# Solta5 for Xiaomi Scooter 5 Pro

## iOS app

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
- **Home**: battery percentage and BMS-reported remaining capacity in mAh, cruise
  control, riding mode, tail light and lock.
  The live dashboard shows speed, DC battery power, voltage, current and Bluetooth
  signal strength. It estimates range from battery energy and odometer data after
  at least 90 seconds of movement and 500 metres of usable measurements. When the
  scooter is off, it shows the last saved battery and odometer, plus the range
  estimate if it was available at disconnect.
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
- **Appearance & Display**: choose a preset or any sRGB accent, adjust the
  Liquid Glass tint, and reorder the native tab bar. Other options include the
  backdrop, battery gauge, speed precision and visible dashboard metrics.
  Changes preview immediately and are saved on the phone.
- **Trips → Performance**: inspect live readings, session peaks and the last two minutes
  of battery power, average speed and estimated motor heating. The last session
  stays visible until the next connection while the app is open.
- **Language**: Solta5 follows the iPhone's preferred language for English and
  French. Open **Settings → App language** in Solta5 to reach the system
  language preference.
- **Ride mode**: full-screen speed with priority Bluetooth reads, live battery
  power, estimated motor heating, hold-to-lock, and a screen that stays awake.
- **Changelog**: read the bundled release history under Settings → About.

### Record and revisit rides

Solta5 starts a local capture automatically when the connected scooter moves.
It keeps a short lead-in and finishes a ride after a minute of detected
stationary time or after the Bluetooth reconnection window expires. You can
also choose **Finish and review** in **Trips**. In **Recent rides**, review
the capture and choose whether to save or discard it. Up to 12 recent rides
stay available for up to seven days. Turn this off in **Settings → Ride
settings** to use manual capture.

Open a saved ride offline to review its summary,
compare up to three metrics on one timeline and browse the timestamped, typed
readings. Zoom and pan to a specific interval, or select a shorter window in
the live Performance chart. The comparison scales each curve independently.
Both charts offer four smoothing strengths. The cursor and export keep
the original values. Use the ride's action menu to export a ZIP with
CSV, JSON Lines, a manifest and a data guide, or to delete the ride after
confirming.

Background readings are enabled by default for a connected scooter, even
without a recording. Solta5 uses Core Bluetooth's central background mode and
switches to a focused set of live measurements. Updates can continue while the
iPhone is locked when iOS delivers Bluetooth events. iOS controls when the app
runs and when Bluetooth data is available. Change this preference in
**Settings → Connection → Background readings**. If the connection drops
during a capture, the recorder gives the same scooter a chance to reconnect.
After an interruption or app restart, complete measurements from a temporary
capture are available under **Recent rides**.

### Live measurements on Scooter 5 Pro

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

| Path | Purpose |
|---|---|
| `App/` | SwiftUI interface, Core Bluetooth integration, and app assets |
| `Packages/Solta5Core/` | Scooter protocol, Xiaomi account integration, and Swift tests |
| `project.yml` | XcodeGen project definition |
| `.github/workflows/build.yml` | Tests, iOS builds, and IPA release workflow |
| `CHANGELOG.md` | Version history and release notes |

The [v1.7.0 source tree](https://github.com/gabrielb0x/Solta5/tree/v1.7.0)
contains the historical protocol research and the former companion tools.

## Continuous integration

`.github/workflows/build.yml` runs on every push:

1. **Core tests** — `swift test` on `Packages/Solta5Core` (crypto/protocol vectors).
2. **Build iOS app** — XcodeGen + unsigned `xcodebuild`, repackaged into an IPA.
3. **Release** — on a `v*` tag, publishes a GitHub Release with the IPA attached.
