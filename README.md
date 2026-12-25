# DevoArc module catalogue

The DevoArc IoT Hub app downloads its module list from this repository. Push a change here and
every installed app picks it up on next launch or pull-to-refresh in **Explore**, with no app update.

**What can be published here:** a module's manifest, i.e. name, description, version, icon, accent
colour, supported device models, permissions, features, hardware notes, release notes, release status
(`DRAFT` → `TESTING` → `RELEASED` → `DEPRECATED`), and for **declarative modules** a `runtime`
section that describes the device as data: how to find it over Bluetooth, the bytes to send and
receive, and its control screen. The app builds pairing, link and screen from it, so **a declarative
module needs no app update**. Format: [docs/MODULE_FORMAT.md](docs/MODULE_FORMAT.md); example:
the Bionic Butterfly.

**What cannot:** code. App Store and Play rules forbid downloading executable code, and it would be a
security hole. Products that need more than the declarative format offers (OrbitDrive, BodyCam)
ship their code in the app (`lib/device_modules/registry.dart` in `devoarc-iot-hub`).

## How the app trusts this repo

| Check | Where |
|---|---|
| HTTPS only, ≤ 1 MB, `schemaVersion: 1` | app |
| Every manifest has a SHA-256 `checksum` and an **Ed25519 `signature`** made with the DevoArc private key; the app only has the public key | `bin/publish.dart` signs, the app verifies |
| Unsigned, tampered or wrong-key manifests are dropped (the rest still load) | app |
| Icons are shown only if their bytes match the signed `iconSha256` | app |
| No downgrades: an older manifest never replaces a newer bundled or installed one | app |
| `TESTING` is visible only in development/staging builds; `DRAFT` never | app |
| Offline: last good catalogue is cached and re-verified on every start | app |

So someone who gets write access to this repo still cannot push a module the app will accept without
the private key.

## Layout

```
modules/<moduleId>/manifest.json   source manifest (you edit this)
modules/<moduleId>/icon.png        optional, square PNG ≤ 512 KB (512×512 recommended)
docs/MODULE_FORMAT.md              declarative module format (the "runtime" section)
catalog.json                       generated, signed: what the app downloads
CHANGELOG.md                       dated log of catalogue changes
keys/public_key.txt                public key (built into the app)
bin/  keygen.dart · publish.dart · verify.dart
```

## Publish a change

```sh
dart pub get
# edit modules/<id>/manifest.json (bump "version"!) and/or icon.png
# declarative module? check its runtime with the app's parser first:
(cd ../devoarc-iot-hub && dart run tool/check_module.dart ../devoarc-modules/modules/<id>/manifest.json)
DEVOARC_SIGNING_KEY_FILE=~/.devoarc/module_signing.key \
DEVOARC_MODULES_BASE_URL=https://raw.githubusercontent.com/<owner>/devoarc-modules/main \
dart run bin/publish.dart
dart run bin/verify.dart
git add -A && git commit -m "OrbitDrive 1.0.2" && git push
```

GitHub's raw CDN caches for about 5 minutes. The app uses ETags, so unchanged catalogues cost almost nothing.

**Or sign in CI:** add the private key as the repository secret `DEVOARC_SIGNING_KEY`, push your
manifest change, then run **Actions → Module catalogue → Run workflow → publish**. CI always runs
`dart test` and `bin/verify.dart` on every push and PR, so an unsigned or stale `catalog.json` fails the build.

## Keys

- `dart run bin/keygen.dart` created the key pair once. The private key is at `~/.devoarc/module_signing.key` (`chmod 600`).
  **Back it up in a password manager. Never commit it.** If it's lost you can't publish; if it leaks, rotate it.
- To rotate: generate a new pair, ship an app update with the new `DEVOARC_MANIFEST_PUBKEY`, then re-publish.

## Repository visibility

The app downloads `catalog.json` anonymously, so this repo (or at least the published files) must be
**public**. Never put a GitHub token in the app. To keep the source private, publish `catalog.json` and the icons
as assets of a public Release or on the DevoArc platform/CDN, and point `DEVOARC_MODULES_URL` there.
The app accepts any HTTPS URL.

## Licence

**Proprietary. All rights reserved.** See [LICENSE](LICENSE). This repository is public only so that
DevoArc apps can download the catalogue. You may not copy, modify, redistribute or use it, or any
part of it, for any commercial purpose without written permission from DevoArc.
