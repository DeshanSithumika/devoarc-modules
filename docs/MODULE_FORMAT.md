# Declarative module format (specVersion 1 and 2)

A **declarative module** describes a device as data in its manifest's `runtime` section. The
DevoArc IoT Hub app reads that section and builds the module's pairing flow, Bluetooth link and
control screen itself. Publishing one needs **no app update**: push the manifest here and every
installed app can install it.

Modules with deep integrations (OrbitDrive, BodyCam) stay as code in the app. Everything a
specVersion 1 module can do is listed below. A device that needs more (another transport, a new
kind of widget) needs that capability added to the app once; every later module can then use it.

Reference module: [`modules/devoarc.bionic_butterfly/manifest.json`](../modules/devoarc.bionic_butterfly/manifest.json).

## Workflow

```sh
# 1. write modules/<id>/manifest.json (normal manifest fields + "runtime"), optional icon.png
# 2. check it with the app's own parser (catches typos, unknown names, bad frames):
(cd ../devoarc-iot-hub && dart run tool/check_module.dart ../devoarc-modules/modules/<id>/manifest.json)
# 3. sign, verify, push: see README "Publish a change"
```

Start new modules as `"releaseStatus": "TESTING"`: only development builds show them.

## Shape

```json
"runtime": {
  "kind": "declarative",
  "specVersion": 1,
  "icon": "flutter_dash",
  "transport":   { … how to find and connect … },
  "state":       { … values the controls change … },
  "outputs":     [ … frames the phone sends … ],
  "inputs":      [ … frames the device sends … ],
  "pairing":     { … instructions and checks … },
  "onReconnect": [ … rules after a drop-out … ],
  "screen":      [ … widgets … ]
}
```

Unknown properties are rejected, so a typo fails the check instead of being silently ignored.
An app that only knows an older `specVersion` shows the module as "needs a newer version of the app".

**specVersion 2** (added 2026-12-30, app with `RuntimeSpec.supportedVersion` 2) adds three things:
`firmwareUpdate` (see below), `"optional": true` on input fields, and the `hex()` function. Use
`"specVersion": 2` only when a module needs one of them. Apps built before 2026-12-30 show such a module as
"needs a newer version of the app".

## transport

| Property | Meaning |
|---|---|
| `type` | `"ble"` (the only transport in specVersion 1) |
| `wifi` | specVersion 4: optional Wi-Fi (UDP) link, see below |
| `service` | 128-bit GATT service UUID. The device must advertise it; the app scans for it |
| `namePrefix` | Only devices whose advertised name starts with this are offered during pairing |
| `connectTimeoutMs` | Optional, default 12000 |
| `reconnectDelayMs` | Optional, default 2000. The app retries forever while the screen is open |

## state

Named values the controls change and output frames send. Names: letters, digits, `_`.

```json
"state": {
  "throttle": { "type": "number", "min": 0, "max": 1, "default": 0 },
  "armed":    { "type": "bool", "default": false }
}
```

`type` is `number`, `bool` or `text`. Numbers are always kept within `min`/`max`.

## outputs: frames the phone writes

```json
{ "characteristic": "<uuid>", "periodMs": 40, "withResponse": false, "fields": [ … ] }
```

With `periodMs` (20–10000) the frame is written continuously while connected (good for control
links with a failsafe). Without it, the frame is written once on connect and whenever state changes.

Each field is one of:

| Field | Bytes |
|---|---|
| `{ "type": "u8", "const": 183 }` | a fixed value (magic byte, command id) |
| `{ "type": "u8", "value": "throttle", "scale": 255 }` | an expression × `scale`, rounded, clamped to the type |
| `{ "type": "u8", "counter": true }` | a sequence number, wraps around |
| `{ "type": "bits", "bits": [ { "value": "armed", "bit": 0 } ] }` | booleans packed into one byte |

Types: `u8 i8 u16le i16le u16be i16be u32le i32le`.

## inputs: frames the device sends

```json
{
  "characteristic": "<uuid>", "notify": true, "read": true,
  "match":  [ { "offset": 0, "type": "u8", "equals": 183 } ],
  "fields": [
    { "name": "batteryMv",   "offset": 2, "type": "u16le" },
    { "name": "flightState", "offset": 4, "type": "u8", "labels": ["Disarmed", "Flapping"] }
  ]
}
```

`notify` (default true) subscribes; `read` reads once on connect. Frames that are too short or fail
a `match` are ignored. Each field becomes a name for expressions; a field with `labels` also gives
`<name>Label` (the label at that index). Before the first frame a field is `null` (`has(name)` is false).

specVersion 2: a field with `"optional": true` may be missing because the frame ends before it, for
example when older firmware sends a shorter frame. It does not count towards the minimum frame length.
When it is missing it stays `null`.

## Expressions and text

Conditions, values and icons are **expressions**. Text properties are **templates**: plain text
with `{expression}` parts, e.g. `"Battery {round(pct)}%"` (`{{` and `}}` for literal braces).

| | |
|---|---|
| Values | `12` `0.5` `"text"` `'text'` `true` `false` `null` |
| Names | state variables, input fields, `<field>Label`, `link.connected`, `link.status` |
| Operators | `!` `-` `*` `/` `%` `+` `-` `<` `<=` `>` `>=` `==` `!=` `&&` `\|\|` `c ? a : b`; `+` also joins text |
| Functions | `bit(x, n)` `min(a, b)` `max(a, b)` `clamp(x, lo, hi)` `round(x)` `floor(x)` `abs(x)` `fixed(x, digits)` `choose(i, a, b, …)` `has(name)` `hex(x, width)` (specVersion 2: upper-case hex padded with zeros, `hex(7132, 4)` = `1BDC`) |

Expressions cannot loop or change anything; division by zero gives 0. Using a name that is not
defined fails the check.

## pairing

```json
"pairing": {
  "instructions": "Switch the butterfly on…",
  "require": [ { "when": "version == 1", "message": "Update the butterfly firmware." } ]
}
```

During pairing the app connects once, decodes the first input frame and checks every `require`.

## onReconnect

```json
"onReconnect": [ { "ifLostMs": 2500, "set": { "armed": false } } ]
```

Applied when the link comes back after being down at least `ifLostMs`. Use it to mirror the
device's own failsafe, so the app never re-sends a stale command.

## screen: widgets

Every widget accepts `"visible": <expression>`. Controls are disabled automatically while the
device is not connected, and also when their `enabled` expression is false. A connection status
pill is always shown at the top.

| Widget | Properties |
|---|---|
| `status` | `items`: list of `pill` |
| `pill` | `text`, `tone`, `icon` |
| `banner` | `text`, `tone`, `icon` |
| `text` | `text`, `style`: `body` (default), `title`, `small`, `label` |
| `stat` | `value`, `label`, `icon`, `tone` |
| `card` / `column` | `children` |
| `row` | `children`; `"expand": false` spreads them instead of sharing the width equally |
| `slider` | `bind` (number state), `label`, `display` (text beside it), `vertical`, `enabled` |
| `joystick` | `x`, `y` (number states; return to their default on release), `label`, `size`, `enabled` |
| `toggle` | `bind` (bool state), `label`, `enabled` |
| `button` | `label`, `icon` (expression), `style`: `filled`/`outlined`/`danger`, `highlight`, `enabled`, `haptic`: `light`/`medium`/`heavy`, `actions` |
| `spacer` | `size` |

`tone` is an expression giving `"ok"`, `"warn"`, `"error"`, `"info"`, `"muted"` or `"accent"`.

Button `actions` set state: `[{ "set": "armed", "to": "!armed" }, { "set": "glide", "to": "false" }]`.
All `to` expressions are evaluated first, then applied together.

Icons: `air arrow_back arrow_downward arrow_forward arrow_upward battery_alert battery_full
battery_std bluetooth bolt camera check_circle dark_mode directions_car eco emergency error explore
favorite flight flight_land flight_takeoff flutter_dash gps_fixed home info light_mode lightbulb lock
lock_open mic music_note notifications pause play_arrow power_settings_new refresh rotate_left
rotate_right sensors settings settings_remote speed star stop thermostat timer toys tune videocam
volume_off volume_up warning water_drop wifi`.

## firmwareUpdate (specVersion 2)

Adds an **Update firmware** button to the top right of the device screen. The only method is
`wifiApUpload`, where the device opens its own Wi-Fi access point and accepts the `.bin` file over HTTP:

```json
"firmwareUpdate": {
  "method": "wifiApUpload",
  "ssid": "DevoArc-Butterfly-{hex(unitId, 4)}",
  "password": "devoarc-fly",
  "url": "http://192.168.4.1/update",
  "field": "firmware",
  "user": "devoarc",
  "chip": "esp32c3",
  "maxBytes": 1966080,
  "imageTag": "butterfly",
  "available": "has(fwMajor) && bit(flags, 2) && !armed",
  "blockedText": "{…why not now…}",
  "currentVersion": "{fwMajor}.{fwMinor}.{fwPatch}",
  "instructions": "Keep it powered and close…"
}
```

| Property | Meaning |
|---|---|
| `ssid` | Template: the device's Wi-Fi name, usually built from a unit id the device reports |
| `password` | 8–63 characters. Used for both the WPA2 network and HTTP basic auth (`user`). **This value is public**, because manifests are readable by anyone. It only stops casual access near the device |
| `url`, `field` | The app POSTs `multipart/form-data` with the image in form field `field` (default `firmware`). Success is HTTP 200 with a body that starts with `OK`; anything else counts as failure |
| `chip` | `esp32`, `esp32s2`, `esp32c3`, `esp32s3` or `esp32c6`. The image header must match |
| `maxBytes` | The update slot size. A larger file is refused |
| `imageTag` | Optional. The image must contain `DEVOARCFW|<imageTag>|<version>|`, so the app can show the version and refuse other products' files |
| `available` | Expression: the device can take an update now. When it is false (and Bluetooth is connected), Install is disabled and `blockedText` is shown |
| `currentVersion` | Template: the installed version, shown on the screen and compared after the restart |

The app checks every file before sending it. It must start with `0xE9`, have the right chip id, have
an app description (which refuses bootloader and "merged" images), fit in `maxBytes`, and carry the tag
when `imageTag` is set. The app then joins the Wi-Fi from inside the app (Android "connect to device"
dialog, iOS "Join network" prompt), uploads with a progress bar, gives the phone's normal network back,
and waits up to 45 s for the Bluetooth link to return. Firmware side: write the image to the other
OTA slot, so a failed upload keeps the old firmware. Reference:
`DevoArc-Bionic-Butterfly/firmware/butterfly/wireless_update.h`.

## specVersion 3 (2026-12-31)

Added for device settings, text and logs. Anything below in a module needs `"specVersion": 3`; apps that only know version 2 show the module as needing an app update.

| Where | Addition |
|---|---|
| `transport.mtu` | MTU the app asks for after connecting (23–517; Android only, iOS negotiates itself). |
| `state.<name>.from` | Expression over device fields. When the device sends values, the variable takes the result **without sending anything**. If the user changed the variable in the last 0.8 s, it waits until they stop. Use it for settings the device stores. |
| state `"type": "text"` | Text variable (for `textInput` and `str` output fields). |
| `outputs[].sendOnConnect` | `false`: not written when the link comes up, only when one of its own values changes. Use it for settings frames, so the app does not overwrite what the device saved. |
| output field `"type": "str"` | One length byte, then up to `maxLength` (1–240) UTF-8 bytes, zero-padded to a fixed size. |
| input field `"type": "str"` | Length byte at `offset`, then the text. |
| input field `"type": "text"` | All bytes from `offset` to the end, as UTF-8. With `"history": N` (1–2000) the app keeps the last N lines received, joining lines split across notifications. |
| `firmwareUpdate.password` | May be a `{…}` template, e.g. `"{has(wifiPw) ? wifiPw : 'devoarc-fly'}"`, so the password the device reports is used. |
| expressions | `len(text)`. |

New widgets and properties:

| Widget | Properties |
|---|---|
| `choice` | `bind` (number state), `label`, `options`: `[{ "value": 1, "label": "SG90" }, …]` (2 or more), `enabled`: segmented buttons |
| `textInput` | `bind` (text state), `label`, `hint`, `obscure` (password with show/hide), `minLength`, `maxLength`, `saveLabel`, `enabled`: the value is set only when Save is pressed |
| `log` | `field` (an input `text` field with `history`), `height`: a scrolling log with Copy and Clear |
| `card` | `title`; `"collapsed": true/false` makes the card a fold-out section (closed or open at first) |
| `slider` | `step` |

Other behaviour changes in the app (all versions): an on-change frame is written only when one of the values it reads changes, and if a value changes while the previous write is still in flight, the latest value is written when it finishes instead of being dropped.

## specVersion 4 (2027-01-01): Wi-Fi link

Adds `transport.wifi`: the device can also be controlled over its own Wi-Fi access point, with the same frames carried over UDP. A module with `transport.wifi` needs `"specVersion": 4`; apps that only know version 3 show it as needing an app update. Bluetooth stays the main link: pairing, and learning the device's Wi-Fi name and password, still happen over Bluetooth.

```json
"wifi": {
  "ssid": "DevoArc-Butterfly-{has(unitId) ? hex(unitId, 4) : 'XXXX'}",
  "password": "{has(wifiPw) ? wifiPw : 'devoarc-fly'}",
  "host": "192.168.4.1",
  "port": 4210,
  "channels": ["6f1a0002-…", "6f1a0003-…", "6f1a0004-…", "6f1a0005-…", "6f1a0006-…"]
}
```

| Property | Meaning |
|---|---|
| `ssid` | Template over device fields: the device's Wi-Fi name (as `firmwareUpdate.ssid`) |
| `password` | Template over device fields, or plain text of 8–63 characters (WPA2). **Public** like every manifest value; a template lets the device report its own |
| `host` | Device address on its own network, usually `192.168.4.1` |
| `port` | UDP port on the device (1–65535) |
| `channels` | Characteristic UUIDs (1–256, none twice). The position in the list is the channel number. Every UUID must be used by an input or output, and every input and output characteristic must be listed |

Protocol (device side):
- Each UDP datagram is `[channel: u8][payload]`. The payload is byte for byte the value of characteristic `channels[channel]`.
- Phone → device: channel + payload is a write. The channel byte alone is a read request; the device answers with `[channel]` + the current value.
- Device → phone: answers and "notifications" go to the address and port of the last datagram the device received. Send something at least every 2 s (the butterfly sends status at 5 Hz); the app counts the link as dropped after 2 s without a datagram and reconnects.
- On connect the app sends a read request on every input channel (repeated every 300 ms) and waits up to `connectTimeoutMs` for the first datagram.

In the app: the device screen shows a **Bluetooth / Wi-Fi** switch. Wi-Fi can be chosen once the device fields that `ssid` and `password` read are known (connect over Bluetooth first). Choosing Wi-Fi stops the Bluetooth link, joins the network from inside the app, and connects over UDP. Screen state (throttle, arm) starts again from the defaults on each switch. Switching back, or leaving the screen, stops the link and gives the phone its normal network back. **Update firmware** is not available while on Wi-Fi. Firmware side: treat Wi-Fi frames exactly like Bluetooth ones, with the same arm guard and failsafe. Reference: `DevoArc-Bionic-Butterfly/documentation/wifi_control.md`.

## Safety

The app stops sending when its screen closes or the app goes to the background. **Put the
safety-critical rules in the firmware** (failsafe on lost frames, arm only at zero throttle, range
limits); the module's screen rules are a convenience on top. For `firmwareUpdate`, the firmware itself
must refuse updates while the device is active. For example, the butterfly closes its update Wi-Fi the
first time it is armed, and ignores control input while an upload is running. Manifests are signed, so only DevoArc
can publish a module the app will run.
