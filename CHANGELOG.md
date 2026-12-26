# Changelog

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
