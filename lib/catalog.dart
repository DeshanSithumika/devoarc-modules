// Copyright (c) 2026 DevoArc. All rights reserved.
// Proprietary and confidential. See LICENSE. Copying or commercial use without permission is prohibited.
/// Catalogue sealing, signing and verification.
///
/// MUST stay byte-for-byte compatible with the app:
///   devoarc-iot-hub/lib/core/security/integrity.dart          (canonical JSON, checksum, Ed25519)
///   devoarc-iot-hub/lib/features/modules/data/module_catalog_source.dart (ManifestVerifier)
library;

import 'dart:convert';

import 'package:crypto/crypto.dart' as c;
import 'package:cryptography/cryptography.dart';

const schemaVersion = 1;

String canonicalJson(Object? value) => jsonEncode(_sort(value));

Object? _sort(Object? v) {
  if (v is Map) {
    final keys = v.keys.map((k) => '$k').toList()..sort();
    return {for (final k in keys) k: _sort(v[k])};
  }
  if (v is List) return v.map(_sort).toList();
  return v;
}

String sha256Hex(List<int> bytes) => c.sha256.convert(bytes).toString();

/// `sha256:<hex>` over the canonical JSON without `checksum` and `signature`.
String checksumOf(Map<String, Object?> manifest) {
  final m = Map<String, Object?>.of(manifest)
    ..remove('checksum')
    ..remove('signature');
  return 'sha256:${sha256Hex(utf8.encode(canonicalJson(m)))}';
}

/// The signed bytes: canonical JSON of the manifest including `checksum`, excluding `signature`.
List<int> signingInput(Map<String, Object?> manifest) =>
    utf8.encode(canonicalJson(Map<String, Object?>.of(manifest)..remove('signature')));

Future<SimpleKeyPair> keyPairFromSeed(String seedB64) => Ed25519().newKeyPairFromSeed(base64Decode(seedB64.trim()));

/// Adds checksum + signature. [manifest] must already contain every published field.
Future<Map<String, Object?>> seal(Map<String, Object?> manifest, SimpleKeyPair key) async {
  final m = Map<String, Object?>.of(manifest)
    ..remove('checksum')
    ..remove('signature');
  m['checksum'] = checksumOf(m);
  final sig = await Ed25519().sign(signingInput(m), keyPair: key);
  m['signature'] = base64Encode(sig.bytes);
  return m;
}

Future<bool> verifyManifest(Map<String, Object?> m, String publicKeyB64) async {
  if (m['checksum'] != checksumOf(m)) return false;
  final sig = m['signature'];
  if (sig is! String) return false;
  try {
    final pk = SimplePublicKey(base64Decode(publicKeyB64.trim()), type: KeyPairType.ed25519);
    return Ed25519().verify(signingInput(m), signature: Signature(base64Decode(sig), publicKey: pk));
  } catch (_) {
    return false;
  }
}

final _id = RegExp(r'^[a-z0-9_.-]{3,64}$');
final _semver = RegExp(r'^\d+\.\d+\.\d+$');
final _hexColor = RegExp(r'^#[0-9A-Fa-f]{6}$');
const _statuses = {'DRAFT', 'TESTING', 'RELEASED', 'DEPRECATED'};
const _transports = {'ble', 'wifiAccessPoint', 'lan', 'cloud', 'usb'};
const _paramTypes = {'integer', 'number', 'boolean', 'string'};

/// Schema checks matching the app's ModuleManifest + CommandSpec parsers. Returns problems.
List<String> validate(Map<String, Object?> m) {
  final e = <String>[];
  void req(String k, bool Function(Object?) ok, String what) {
    if (!ok(m[k])) e.add('$k: $what');
  }

  bool str(Object? v) => v is String && v.trim().isNotEmpty;
  bool strList(Object? v) => v is List && v.every((x) => x is String);

  req('moduleId', (v) => v is String && _id.hasMatch(v), 'lowercase id, 3-64 chars [a-z0-9_.-]');
  for (final k in ['productId', 'name', 'category', 'tagline', 'description']) {
    req(k, str, 'required text');
  }
  req('version', (v) => v is String && _semver.hasMatch(v), 'semantic version x.y.z');
  req('minimumCoreVersion', (v) => v is String && _semver.hasMatch(v), 'semantic version x.y.z');
  req('supportedPlatforms', (v) => v is List && v.isNotEmpty && v.every((p) => p == 'android' || p == 'ios'), 'android and/or ios');
  req('supportedDeviceModels', (v) => strList(v) && (v! as List).isNotEmpty, 'non-empty list of text');
  req('releaseStatus', (v) => _statuses.contains(v), _statuses.join('|'));
  for (final k in ['requiredPermissions', 'supportedFeatures', 'hardwareNotes']) {
    if (m.containsKey(k)) req(k, strList, 'list of text');
  }
  if (m['accentColor'] != null) req('accentColor', (v) => v is String && _hexColor.hasMatch(v), '#RRGGBB');
  final protos = m['communicationProtocols'];
  if (protos != null) {
    if (protos is! List) {
      e.add('communicationProtocols: list');
    } else {
      for (final p in protos) {
        if (p is! Map || !_transports.contains(p['transport']) || p['name'] is! String || p['version'] is! int) {
          e.add('communicationProtocols: each needs transport (${_transports.join('|')}), name, integer version');
        }
      }
    }
  }
  final runtime = m['runtime'];
  if (runtime != null) {
    // Shape only: the full check (widgets, frames, expressions) is the app's own parser, run with
    // `dart run tool/check_module.dart <manifest>` in devoarc-iot-hub before publishing.
    if (runtime is! Map || runtime['kind'] != 'declarative' || runtime['specVersion'] is! int) {
      e.add('runtime: object with "kind": "declarative" and an integer "specVersion"');
    } else if (runtime['transport'] is! Map || runtime['screen'] is! List) {
      e.add('runtime: needs "transport" and "screen"');
    }
  }
  final cmds = m['commands'];
  if (cmds != null) {
    if (cmds is! List) {
      e.add('commands: list');
    } else {
      for (final cmd in cmds) {
        if (cmd is! Map || cmd['name'] is! String) {
          e.add('commands: each needs a name');
          continue;
        }
        for (final p in (cmd['params'] as List? ?? const [])) {
          if (p is! Map || p['name'] is! String || !_paramTypes.contains(p['type'])) {
            e.add('commands.${cmd['name']}: each param needs name and type (${_paramTypes.join('|')})');
          }
        }
      }
    }
  }
  return e;
}
