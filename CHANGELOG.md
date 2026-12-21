# Changelog

## [2.2.1] — 2026-12-21

- Add opt-in automatic unlocking for a selected saved scooter when a foreground connection succeeds and the scooter is parked.
- The unlock PIN takes priority. Automatic unlocking is disabled when a PIN or the lock request option is enabled.

## [2.2.0] — 2026-12-21

- Add a customizable Live Activity for the Dynamic Island and Lock Screen while connected to a scooter.
- Choose from nine telemetry readings for the left, right and expanded positions, with optional app accent color. Outdated readings are hidden.

## [2.1.11] — 2026-12-20

- Add an optional lock request when connecting to a parked scooter in the foreground, with confirmation before locking the motor.

## [2.1.10] — 2026-12-11

- Record the latest front and rear tire pressures from a gauge, with the date of the check saved for each scooter.
- View, configure and restart the 5 Pro’s built-in tire check reminder over Bluetooth.

## [2.1.9] — 2026-12-05

- Refresh the native tab bar immediately when switching between titles and icons only.

## [2.1.8] — 2026-12-05

- Add an appearance setting to show tab titles or use icons only in the Liquid Glass tab bar.

## [2.1.7] — 2026-12-05

- Fix remaining range staying blank when the scooter reports its normal 100-metre odometer steps. The estimator can also use those steps when the motion flag is missing.

## [2.1.6] — 2026-12-04

- Home displays the remaining battery capacity in mAh reported by the scooter’s BMS.
- The Home dashboard estimates remaining range from the battery consumption and distance measured during the current ride. It waits for at least 90 seconds of movement and 500 metres of usable data.
- Home shows the connected scooter’s measured Bluetooth signal in dBm and as bars.
- Live battery power, draw and charging labels now follow the app’s French language setting.
- Improve text and icon contrast on prominent Liquid Glass buttons, including with a white accent.

## [2.1.4] — 2026-12-03

- Trips uses the native navigation title and Liquid Glass segmented picker, with a fade between sections.
- Switches and sheets use iOS system materials. Selected dashboard controls and badges use tinted Liquid Glass.

## [2.1.3] — 2026-12-03

- Keep the Trips heading above the scrolling content and fade between Trips and Performance. The transition respects Reduce Motion.
- Apply the chosen accent to selections, controls, gauges and charts. Overlay charts distinguish measurements by line pattern.

## [2.1.2] — 2026-12-03

- The tab bar now has four tabs. Switch between Trips and live Performance inside the Trips tab. Existing custom tab orders keep their other positions.

## [2.1.1] — 2026-12-03

- Add Very strong (12 s) and Ultra strong (24 s) smoothing to recorded ride and live Performance charts. Original measurements remain available through the cursor and in ride exports.

## [2.1.0] — 2026-12-03

### Trips and settings

- Solta5 starts capturing when the connected scooter moves, including a short lead-in. Finish and review a ride yourself or let the app finish it after a stop or a lost connection.
- Open **Trips → Recent rides** to review, save, or discard a capture. Solta5 keeps up to 12 recent rides on the phone for up to seven days. Saved rides remain in their own library.
- Settings group connection, ride behavior, scooter and account management, security, and diagnostics into separate screens. Automatic capture is on by default and can be turned off in ride settings.

## [2.0.0] — 2026-12-01

### Charts and language

- Zoom into a recorded ride and move across its timeline. The live Performance chart can also show shorter windows.
- Choose Off, Light or Strong chart smoothing. The cursor still shows original values, and the chart preserves gaps in the data.
- Solta5 is available in English and French. Change the app language in iOS Settings.

## [1.10.0] — 2026-12-01

### Ride review

- Open a saved ride for a summary of the available readings and compare multiple metrics against the same timeline.
- Share a ZIP containing timestamped telemetry in CSV and JSON Lines, plus a manifest and a guide to the data.
- Delete a saved ride after confirming the action.

### Bluetooth

- Background readings are enabled by default for a connected scooter, even when no recording is active. The app keeps processing Bluetooth events when iOS delivers them, including while the screen is locked.

## [1.9.0] — 2026-12-01

### Appearance

- Pick any sRGB accent with the system color picker. Adjust the glass treatment and tint strength, and change the order of the native tab bar.
- The dashboard's action buttons use native Liquid Glass and follow the selected appearance. Text and icons adjust for contrast.

### Ride recording

- Start and stop an on-device ride recording in **Trips**. Reopen saved rides offline to browse every captured reading and inspect interactive charts.
- Bluetooth background mode keeps accepting readings when iOS delivers updates while the app is backgrounded or the phone is locked. Recording pauses when the scooter disconnects and can resume with the same scooter.
- Complete readings remain available after an interrupted recording. Charts break where the selected measurement was unavailable.

## [1.8.0] — 2026-11-29

### Performance

- The new Performance tab shows live battery power, average speed and motor heat estimates. It charts the last two minutes and keeps session peaks visible after disconnecting.
- The chart refreshes once per second while live values update when data arrives. Gaps show when readings are unavailable.

### App and Bluetooth

- Read the release history offline in **Settings → About → Changelog**.
- The Disconnect icon and label use the destructive action color with any accent.
- Live telemetry gets a turn between queued commands, including while a setting is waiting to be verified.
- Bluetooth accepts authenticated reports that arrived out of order and keeps newer readings when an older report follows them.

## [1.7.0] — 2026-11-27

### Live dashboard

- The battery gauge uses the scooter's reported percentage. The dashboard also shows corrected battery watts, voltage and current, and estimates motor heat loss and temperature rise.
- Speed, battery power and electrical readings refresh independently. Ride mode puts average speed and watts together, and shows when a reading is still pending or has become stale.
- **Settings → Appearance & Display** adds 14 saved preferences, including accent, backdrop, glass, battery gauge, visible metrics and tab behavior. A live preview shows how the choices look.

### Bluetooth

- Due reads run as soon as the previous transaction completes. Live telemetry has priority and slow settings and trip reads use spare capacity. Notifications update their properties immediately and defer redundant reads.
- Solta5 can send eligible GETs to BLE firmware `2.7.0_0015` in one 21-byte request when the link supports it. It falls back to the established fragmented request when necessary.
- Transaction deadlines cover fragmented replies. Login advances as soon as the scooter confirms the final authentication stage.

## [1.6.0] — 2026-10-22

### New
- **Mode X is now a real, selectable speed mode** (P / D / S / X). Confirmed
  on-device: X is the reserved mode that caps the scooter at ~10 km/h. You can pick
  it from the Home tab and from the ride screen.
- **No "stop to change" restriction.** Any setting — including the speed mode — can
  now be changed **while riding**. The scooter still decides whether to accept it.
- **Speed mode is tappable on the full-screen ride view**, so you can switch
  P/D/S/X mid-ride.

### Notes
- This is the ceiling of what's changeable over Bluetooth. **Kick-start speed and a
  stronger acceleration are NOT Bluetooth settings** — they live in the motor
  controller's calibration (NVM), which the MIoT protocol doesn't expose. Changing
  them means flashing patched MCU firmware (brick risk), done from the Pi tooling,
  not the app. See `research/MODIFIABLE_OPTIONS.md`.

## [1.5.1] — 2026-10-22

### Fixed
- **Secure login failing with "Stage A: device public key not received".** The
  v1.4.0 "faster connection" change made the MNG handshake proceed before the
  scooter's Bluetooth chip was ready for the stage-A key exchange. Restored the
  proven handshake timing from the reference implementation — connecting is a touch
  slower again, but reliable.
- The secure-login handshake steps now show in **Settings → Diagnostics →
  Activity**, so a failed connection can be diagnosed from the phone.

## [1.5.0] — 2026-10-22

A deep pass over the BLE/MCU research for anything else reachable from the app.

### New
- **Hardware info**: the Scooter tab now shows the **Bluetooth chip** (RTL8762C)
  and the Developer screen shows BLE + MCU firmware, read from the chip's info
  channel (`0x001c` / `0x0004`) — no login needed.
- **Live updates** (Settings → Connection, opt-in): applies the scooter's own
  change-pushes on `0x001b` between polls, for snappier speed/status.
- **Range algorithm** (`2.11`) is now read and shown.
- **Battery**: adds pack **capacity (Ah)** and **total charge time**, decoded from
  the battery info blobs.
- **Developer screen** gained a lot:
  - **Experimental toggles** for properties Xiaomi leaves read-only — **ASR**
    (`2.10`), **fake shutdown** (`2.18`), **lock alarm** (`3.4`).
  - **Restore scooter settings** (`4.6`, write-only) with confirmation.
  - The raw explorer now does **Read / Write / Action** (GET op=2, SET op=0,
    ACTION op=5) for any `siid.piid`, with a confirmation before any write.

### Notes
- Honest boundary from the research: the raw motor/controller telemetry (per-phase
  currents, FOC, the speed-limit PID) lives on the MCU and is **not** reachable
  over Bluetooth — the BLE chip only exposes the MIoT properties the app already
  reads. Experimental writes/actions may be refused by the scooter (harmless).

## [1.4.0] — 2026-10-22

### New
- **Liquid Glass switches**: every on/off setting now uses a glass switch — a
  translucent glass track that fills white when on — to match the glass controls
  and tab bar.
- **Developer options** (opt-in, in Settings): a **raw property explorer** that
  reads any `siid.piid` live (read-only, secrets stay hidden), and an
  **experimental "Try mode X / Performance"** button that sends the unreleased
  riding mode 4 the official app never sends (the scooter may simply refuse —
  that's harmless).

### Changed
- **Much faster connection.** The secure-login handshake used to wait out fixed
  "silence" windows — about 7–8 seconds of dead time on every connect. It now
  continues the instant each expected packet arrives, so connecting is several
  seconds quicker with no change to the protocol.

### Notes
- Research confirms Solta5 already exposes **every officially-writable setting**;
  there is no untapped set of standard toggles. Service `5.x` and a few other
  properties are unsupported on this firmware. Raising the built-in ~25 km/h
  speed cap would need a firmware/NVM write, which Solta5 never does.

## [1.3.0] — 2026-10-18

### New
- **Redesigned app** around the system **Liquid Glass tab bar** — Home, Scooter,
  Trips, Settings. It shrinks while you scroll, and a **status bar above it**
  shows the scooter's battery and range with a cruise-control button on every tab
  (tap it to jump to Home).
- **Speed mode P / D / S** on the Home tab (walk / standard / sport — the same
  modes as the power button). It only changes while the scooter is standing still.
- **Scooter tab** with real controls for every safe setting: energy recovery
  (weak / medium / strong), traction control, smart downhill, hill parking, tail
  light, automatic headlight, ambient light (models that have it), units,
  Bluetooth search. Controls switch instantly and confirm with the scooter.
- **Battery details**: health, charge cycles, temperature, energy delivered,
  deep discharges, last extreme-temperature event. **Device details**: firmware,
  battery firmware, production / activation dates, tyre reminder. **All values**
  lists everything the scooter reports.
- **Trips tab**: the current ride, odometer, totals and the scooter's ride log.
- **Works with the scooter off**: the last known battery, range, odometer and
  ride log are kept on the iPhone and shown until the next connection.
- First launch walks you through adding the scooter; the Xiaomi account and the
  manual key moved to Settings, with a two-step PIN setup.

### Changed
- Ride mode reads the speed about twice as often, shows the speed mode, and is a
  proper full-screen view.
- The "Edit all settings" switch is gone: each setting is an explicit control.
  The lock still asks for confirmation (and the PIN to unlock); factory reset
  and firmware are never exposed.
- Content sits on quiet solid cards; Liquid Glass is used for controls and
  navigation, as Apple recommends (fewer glass layers on screen, smoother).

### Fixed
- Speeds and distances showed "km/h" / "km" even when the scooter is set to
  miles.

## [1.2.0] — 2026-10-18

### Fixed
- **PIN-protected shared scooters**: tapping a device shared to your account
  with a Mi Home sharing PIN now opens a prompt to enter that PIN, so you can
  actually fetch its key. Before, it only showed an error with no way to type
  the PIN.

### Changed
- Settings moved out of the loose gear button and into a floating Liquid Glass
  navbar at the bottom of the screen (Scooter / Settings). The dashboard's
  Settings menu entry was removed in favour of the navbar.

## [1.1.0] — 2026-10-18

### Fixed
- **Xiaomi password sign-in**: the identity check said "we emailed you a code"
  while Xiaomi sent nothing. The app now asks Xiaomi which method the account
  uses (`identity/list`: SMS or email), sends the code with the matching
  endpoint and the session's `ick` cookie, and shows Xiaomi's real answer
  (sent / captcha needed / refused + reason). You can resend, switch between
  SMS and email, or open Xiaomi's own verification page as a fallback.
- Finishing the identity check now completes the sign-in reliably (manual
  redirect handling, fresh `serviceLogin` once the device is trusted).
- **Captcha** on password sign-in is now shown and can be answered (it used to
  stop the login with an error).
- Mi Cloud API calls send the `MIOT-ENCRYPT-ALGORITHM` headers Xiaomi expects,
  and plain-JSON error replies are understood.
- QR sign-in stops polling when the sheet is closed; new "sign in on Xiaomi's
  site" option for people with only one phone.

### New
- **Cruise control** card on the dashboard and in ride mode: one tap on/off,
  live state from the scooter.
- **Settings › Cruise control › Turn on when connected**: switches cruise
  control on every time the phone connects to the scooter.
- **Automatic connection**: the scooter is recognised by its MAC (MiBeacon
  advertisement), the app connects as soon as it is nearby and reconnects
  after a drop. Can be turned off in Settings.
- Quick tail-light and lock tiles; lock asks for confirmation (and the PIN).
- Sign-in log (no passwords, codes or tokens) to diagnose a failing login.

### Changed
- **Black & white** design: true-black background, white ink, Liquid Glass
  panels; colour only for faults, low battery and warnings.
- Bluetooth: connection/discovery timeouts, notifications enabled before the
  login starts, write type matched to each characteristic, failed connections
  are closed cleanly.

## [1.0.0] — 2026-10-17

First release of the **Solta5** iOS app — a native, full Liquid Glass companion
for the Xiaomi Scooter 5 Pro, plus an English-only, Linux-compatible toolchain.

### iOS app (Swift / SwiftUI, iOS 26 Liquid Glass)
- Sign in to your Xiaomi account by **password** (with email 2-factor) or **QR code**.
- Pulls your scooter list from the cloud and fetches the per-scooter login key (LTMK).
- Connects to the scooter over Bluetooth (CoreBluetooth) with the real security-chip
  login (ECDH P-256 + HKDF + AES-CCM) ported 1:1 from the proven reference and
  unit-tested against canonical vectors.
- **Displays everything**: battery ring + health, speed, range, power, voltage,
  current, mode, faults, temperatures, mileage, ride log, firmware/serials, and more.
- **Safe controls** (opt-in): lock/unlock, lights, cruise, energy recovery, units,
  and the other non-destructive toggles — with an optional unlock PIN.
- Full-screen **ride mode** with a big speedometer and hold-to-lock.

### Project
- Entire codebase and docs translated to **English** (Russian and French removed).
- Made **Linux-compatible** (serial-port auto-detection, cross-platform paths).
- CI builds an **unsigned IPA** on every push and publishes a GitHub release on each `v*` tag.
