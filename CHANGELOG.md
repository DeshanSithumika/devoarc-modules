# Changelog

## [Unreleased] 2026-12-25: Companion module 0.1.0

- New declarative module `modules/devoarc.companion/` (manifest + icon) for the DevoArc Companion desk robot (`../DEVOARC-COMPANION-V1`).
  - Release status `TESTING`, version 0.1.0.
  - BLE service `7c0a0001-3d52-4f1e-b6a8-2e9d5c4a1c01`; the frames are specified in `DEVOARC-COMPANION-V1/docs/08_BLE_PROTOCOL.md`.
  - The icon is rendered from the product's CAD model.
- Checked with the app's parser (`devoarc-iot-hub/tool/check_module.dart`): ✓ 8 state variables, 1 output / 1 input frame, 9 screen widgets.
- `catalog.json` was re-signed locally with `bin/publish.dart` (5 modules; it also carries the already-listed Bionic Butterfly BLDC 0.1.0). `bin/verify.dart` passes and `dart test` passes (5/5).
- Committed and pushed to `main` on 2026-12-25 (commit `82a1862`). The Bionic Butterfly BLDC module folder was committed too, because `catalog.json` already referenced its icon.
