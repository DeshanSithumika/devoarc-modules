# Changelog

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
