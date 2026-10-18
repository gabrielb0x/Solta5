# Changelog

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
