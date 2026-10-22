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

## The one hidden write: riding mode X (4)

`1.1 RIDING_MODE` values: `11`=P(walk), `2`=D, `3`=S, **`4`=X (PERFORMANCE,
reserved/unreleased)** (REPORT §71.1, §1156). The official app never sends 4, and
the live sweep only ever observed `{2, 3, 0x0B}` on this scooter (§34.2), so 4 is
**unconfirmed** here — the controller may reject it. A rejected SET just returns a
status error (harmless). Exposed in the app under Settings → Developer → "Try mode
X / Performance" so it is an informed, opt-in choice.

## Speed cap — why "35 km/h" is not a toggle (REPORT §71.4/§71.5)

The limit is the discrete RIDING_MODE, not a number. The firmware's built-in
ceiling is ~25 km/h (target const 522; sport clamps to `u16@0x326 ≤ 522`). Going
higher means writing the NVM calibration word — a firmware/NVM write, which this
project does not do. So the speed cap stays off the table by design.
