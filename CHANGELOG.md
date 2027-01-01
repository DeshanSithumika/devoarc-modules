# Changelog

## [Unreleased] 2027-01-01: Bionic Butterfly module 0.6.0: Wi-Fi link (format specVersion 4), Perch button, DS041MG label

- **Owner's request (2027-01-01):** control the butterfly over Wi-Fi from the module; owner chose the butterfly's own hotspot.
- **Module format specVersion 4** (`docs/MODULE_FORMAT.md`): optional `transport.wifi` (ssid/password templates, host, UDP port, channel list). The IoT Hub app gained the UDP transport and a Bluetooth / Wi-Fi switch (`devoarc-iot-hub/docs/STATUS.md`, 2027-01-01). IoT Hub builds that know only specVersion 3 will show this module as needing an app update, **so publish it only together with the new app build**.
- **Butterfly manifest 0.6.0:** specVersion 4, `transport.wifi` (192.168.4.1:4210, channels 6f1a0002–6f1a0006), feature `wifiFlightControl`, hardware note. The servo choice "SDS1601 (flight)" is now "DS041MG / SDS1601 (flight)", with the same value.
- Checked: `check_module` OK against the new app parser; app `flutter test` 185 passed, `flutter analyze` clean; `publish` + `verify` OK (catalog signed locally 2027-01-01).
- **Pushed to `main` on 2027-01-01** at the owner's request, after the new app build was installed on the Pixel 9a.

### Earlier the same day: [Unreleased] 2027-01-01: Bionic Butterfly module 0.6.0: Perch button

- **Owner's request (2027-01-01):** perch mode for the butterfly (firmware 0.6.0, `DevoArc-Bionic-Butterfly/CHANGELOG.md`).
- **Butterfly manifest 0.6.0:** `perch` state sent as control flag bit 2; a Perch button (enabled while armed) next to Glide; Arm, Glide and Stop clear it; flightState 6 = "Perching"; feature `perchMode`. Firmware older than 0.6.0 ignores the bit and glides.
- Checked: `tool/check_module.dart` OK; `bin/publish.dart` + `bin/verify.dart` OK (catalog signed locally, 2027-01-01). **Not pushed**; the app fixture `devoarc-iot-hub/test/fixtures/butterfly_manifest.json` is still the 0.5.0 copy.

## [Unreleased] 2026-12-31: Bionic Butterfly module 0.5.0: settings, Wi-Fi and live log (format specVersion 3)

- **Owner's request (2026-12-30):** control Wi-Fi and the butterfly's settings from the module, set the Wi-Fi password in the module, and show logs in an Advanced section with a switch. Owner's choices: Wi-Fi controls in the app; wing motion, trims, servo and battery; log toggle in Advanced.
- **Module format specVersion 3** (`docs/MODULE_FORMAT.md`): device-synced state (`from`), `sendOnConnect`, text fields (`str`, `text` with `history`), `transport.mtu`, template `firmwareUpdate.password`, `len()`, and the `choice`, `textInput` and `log` widgets, foldable titled cards and slider `step`.
- **Butterfly manifest 0.5.0:** Settings, Wi-Fi and Advanced sections (shown with butterfly firmware 0.5.0; older firmware gets an update banner); frames match `ButterflyCore/src/bf_settings.h`; the update password comes from the butterfly (falls back to `devoarc-fly` for 0.4.0).
- Checked: `tool/check_module.dart` OK; `bin/publish.dart` and `bin/verify.dart` OK (catalog signed locally, 2026-12-31).
- **Pushed to `main` on 2026-12-31** (commit 4bd98c8) at the owner's request, after the new app build was installed on the Pixel 9a. IoT Hub builds that only know specVersion 2 show this module as needing an app update.

## [Unreleased] 2026-12-30: Bionic Butterfly module 0.4.0: firmware update from the app (format specVersion 2)

- **Owner's request (2026-12-30):** check the IoT Hub module and set up firmware updates through it. This follows the butterfly's new Wi-Fi update window (`DevoArc-Bionic-Butterfly/documentation/wireless_update.md`).
- **Module format specVersion 2** (`docs/MODULE_FORMAT.md`):
  - a new `firmwareUpdate` section (method `wifiApUpload`);
  - `"optional": true` input fields;
  - a `hex()` function.
  specVersion 1 modules are unchanged.
- **Butterfly manifest 0.4.0:**
  - `specVersion` 2;
  - four optional status fields added by firmware 0.4.0: `fwMajor`/`fwMinor`/`fwPatch` (bytes 7–9) and `unitId` (u16be, bytes 10–11);
  - `firmwareUpdate` set to Wi-Fi `DevoArc-Butterfly-{hex(unitId, 4)}`, `http://192.168.4.1/update`, user `devoarc`, chip esp32c3, 1,966,080-byte slot, tag `butterfly`;
  - a banner that shows the firmware version while the update window is open.
  Firmware older than 0.4.0 still pairs and flies (its 7-byte status still decodes), but the app explains that it cannot update it.
- **Checks:**
  - `check_module` ✓ for all 4 declarative modules;
  - `publish` + `verify` ✓ for 6 modules (signed locally);
  - `dart test` 5/5;
  - app `flutter test` 157 passed, `flutter analyze` clean;
  - the real 0.4.0 `butterfly.ino.bin` (1,310,448 bytes) passes the app's file check, and the merged `.bin` is refused.
- **Pushed to `main` at the owner's request (2026-12-30, commit `1ae41c0`).** Apps built before 2026-12-30 now show the butterfly as "needs a newer version of the app" until they are rebuilt with specVersion 2 support.
- **Not yet tried on a phone.**

## [Unreleased] 2026-12-26: Mini Drone module 0.1.2: full control, faster link

- **Owner's request:** "give full control to iot hub module and module need to responsive".
- **Faster link:**
  - The control frame goes out every 20 ms (was 40 ms; 20 ms is the app's minimum `periodMs`).
  - A second, identical on-change frame (no `periodMs`) sends at once when a stick, slider or button changes, so Arm and Stop don't wait for the next tick.
  - Firmware side (same day): status every 100 ms (was 200), and a 7.5–15 ms BLE connection interval is requested.
- **New Bench card** (shown when not flying, enabled when disarmed):
  - motor test buttons M1–M4 (1.5 s at the firmware's test power, props off);
  - Calibrate level.
  - These are sent as a command in flags bits 2–4 plus a 2-bit tick in bits 5–6 (new state `cmd`, `cmdTick`). The frame is still 7 bytes and protocol v1: older firmware ignores the bits, and older modules send 0.
- **Text:** describes the brushed build (7 × 20 mm coreless motors, 2 × TB6612FNG). The battery shows "not measured" (the owner's drone has no battery divider). Hardware notes updated.
- **Checks:** `check_module` ✓ (9 state variables, 2 output frames, 12 widgets). The app's own `FrameCodec` encodes byte 5 = 0x76 for land + level + tick 3, matching the firmware host test. `verify` ✓ for 6 modules; `dart test` 5/5.
- **Not yet tried on a phone.**
- Pushed to `main` at the owner's request (commit `fe05f20`).

## [Unreleased] 2026-12-25: Mini Drone module 0.1.1 released

- `modules/devoarc.mini_drone/` set to `RELEASED` at the owner's request, version 0.1.0 → 0.1.1 (no other change). Every installed app now lists it, not only development builds.
- Note: the drone hardware has not been built or flown yet; the manifest's hardware notes still say "Design stage: not yet built or flown."

## [Unreleased] 2026-12-25: Mini Drone module 0.1.0

- New declarative module `modules/devoarc.mini_drone/` (manifest + icon) for the DevoArc Mini Drone, a 75 mm brushless quadcopter (`../DEVOARC-MINI-DRONE-V1`).
  - Release status `TESTING`, version 0.1.0.
  - BLE service `4d1c0001-8a2f-4e6b-b3d7-91e5a0c4d301`; the frames are specified in `DEVOARC-MINI-DRONE-V1/docs/08_CONTROL_PROTOCOL.md`.
  - Screen: throttle slider, a turn (yaw) stick and a move (roll/pitch) stick, Arm/Disarm/Reset, Land and Stop buttons, and battery, attitude and motor status. The yaw stick's vertical axis is bound to a spare state (`yawStickY`) that is not sent, because a specVersion 1 joystick always has two axes.
  - The icon is drawn with a Python script (top view of the quad in the module's orange). Not rendered from CAD: there is no CAD model of this product yet.
- Checked with the app's parser (`devoarc-iot-hub/tool/check_module.dart`): ✓ 7 state variables, 1 output / 1 input frame, 11 screen widgets.
- `catalog.json` was re-signed locally with `bin/publish.dart` (6 modules). `bin/verify.dart` passes and `dart test` passes (5/5).
- Committed and pushed to `main` on 2026-12-25 at the owner's request. Only development and staging builds of the app show it while it is `TESTING`.

## [Unreleased] 2026-12-25: Companion module 0.1.0

- New declarative module `modules/devoarc.companion/` (manifest + icon) for the DevoArc Companion desk robot (`../DEVOARC-COMPANION-V1`).
  - Release status `TESTING`, version 0.1.0.
  - BLE service `7c0a0001-3d52-4f1e-b6a8-2e9d5c4a1c01`; the frames are specified in `DEVOARC-COMPANION-V1/docs/08_BLE_PROTOCOL.md`.
  - The icon is rendered from the product's CAD model.
- Checked with the app's parser (`devoarc-iot-hub/tool/check_module.dart`): ✓ 8 state variables, 1 output / 1 input frame, 9 screen widgets.
- `catalog.json` was re-signed locally with `bin/publish.dart` (5 modules; it also carries the already-listed Bionic Butterfly BLDC 0.1.0). `bin/verify.dart` passes and `dart test` passes (5/5).
- Committed and pushed to `main` on 2026-12-25 (commit `82a1862`). The Bionic Butterfly BLDC module folder was committed too, because `catalog.json` already referenced its icon.
