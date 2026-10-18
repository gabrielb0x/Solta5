# Changelog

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
