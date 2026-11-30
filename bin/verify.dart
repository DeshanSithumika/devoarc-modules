// Copyright (c) 2026 DevoArc. All rights reserved.
// Proprietary and confidential. See LICENSE. Copying or commercial use without permission is prohibited.
// Verifies catalog.json exactly as the app will: schema, checksums, signatures with
// keys/public_key.txt, icon hashes, and that it is up to date with modules/. Used by CI.
//   dart run bin/verify.dart
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

import 'package:devoarc_modules/catalog.dart';

Future<void> main() async {
  final pub = File('keys/public_key.txt').readAsStringSync().trim();
  final f = File('catalog.json');
  if (!f.existsSync()) {
    stderr.writeln('catalog.json missing: run bin/publish.dart');
    exit(1);
  }
  final doc = jsonDecode(f.readAsStringSync()) as Map<String, Object?>;
  var ok = doc['schemaVersion'] == schemaVersion;
  if (!ok) stderr.writeln('schemaVersion must be $schemaVersion');
  final mods = (doc['modules']! as List).cast<Map<String, Object?>>();
  final seen = <String>{};
  for (final m in mods) {
    final id = '${m['moduleId']}';
    final problems = validate(m);
    if (!seen.add(id)) problems.add('duplicate moduleId');
    if (!await verifyManifest(m, pub)) problems.add('checksum/signature invalid');
    final icon = File('modules/$id/icon.png');
    if (m['iconSha256'] != null && (!icon.existsSync() || sha256Hex(icon.readAsBytesSync()) != m['iconSha256'])) {
      problems.add('icon.png does not match iconSha256 (re-run publish)');
    }
    final src = File('modules/$id/manifest.json');
    if (src.existsSync()) {
      final s = (jsonDecode(src.readAsStringSync()) as Map).cast<String, Object?>();
      for (final k in s.keys) {
        if (canonicalJson(s[k]) != canonicalJson(m[k])) problems.add('"$k" differs from modules/$id/manifest.json (re-run publish)');
      }
    } else {
      problems.add('no modules/$id/manifest.json');
    }
    print('${problems.isEmpty ? '✓' : '✗'} $id ${m['version']}${problems.isEmpty ? '' : '\n  ${problems.join('\n  ')}'}');
    ok &= problems.isEmpty;
  }
  for (final d in Directory('modules').listSync().whereType<Directory>()) {
    final id = d.uri.pathSegments.where((s) => s.isNotEmpty).last;
    if (!seen.contains(id) && File('${d.path}/manifest.json').existsSync()) {
      stderr.writeln('✗ $id is not in catalog.json (re-run publish)');
      ok = false;
    }
  }
  exit(ok ? 0 : 1);
}
