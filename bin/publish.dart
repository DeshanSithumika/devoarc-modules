// Copyright (c) 2026 DevoArc. All rights reserved.
// Proprietary and confidential. See LICENSE. Copying or commercial use without permission is prohibited.
// Builds and signs catalog.json from modules/<moduleId>/manifest.json (+ optional icon.png).
//
//   DEVOARC_SIGNING_KEY_FILE=~/.devoarc/module_signing.key \
//   DEVOARC_MODULES_BASE_URL=https://raw.githubusercontent.com/<owner>/devoarc-modules/main \
//   dart run bin/publish.dart
//
// (CI may pass the key itself in DEVOARC_SIGNING_KEY instead of a file.)
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

import 'package:devoarc_modules/catalog.dart';

Future<void> main() async {
  final env = Platform.environment;
  final keyB64 = env['DEVOARC_SIGNING_KEY'] ??
      (env['DEVOARC_SIGNING_KEY_FILE'] != null
          ? File(env['DEVOARC_SIGNING_KEY_FILE']!.replaceFirst('~', env['HOME'] ?? '~')).readAsStringSync()
          : null);
  if (keyB64 == null || keyB64.trim().isEmpty) {
    stderr.writeln('Set DEVOARC_SIGNING_KEY or DEVOARC_SIGNING_KEY_FILE.');
    exit(2);
  }
  final base = env['DEVOARC_MODULES_BASE_URL'];
  if (base == null || !base.startsWith('https://')) {
    stderr.writeln('Set DEVOARC_MODULES_BASE_URL to the HTTPS base URL the repository is served from.');
    exit(2);
  }
  final key = await keyPairFromSeed(keyB64);
  final pub = base64Encode((await key.extractPublicKey()).bytes);
  final expectedPub = File('keys/public_key.txt').readAsStringSync().trim();
  if (pub != expectedPub) {
    stderr.writeln('Signing key does not match keys/public_key.txt. Wrong key?');
    exit(2);
  }

  final dirs = Directory('modules').listSync().whereType<Directory>().toList()..sort((a, b) => a.path.compareTo(b.path));
  final sealed = <Map<String, Object?>>[];
  var failed = false;
  for (final d in dirs) {
    final id = d.uri.pathSegments.where((s) => s.isNotEmpty).last;
    final mf = File('${d.path}/manifest.json');
    if (!mf.existsSync()) continue;
    final m = (jsonDecode(mf.readAsStringSync()) as Map).cast<String, Object?>()
      ..remove('checksum')
      ..remove('signature');
    if (m['moduleId'] != id) {
      stderr.writeln('$id: folder name must equal moduleId (${m['moduleId']})');
      failed = true;
      continue;
    }
    final icon = File('${d.path}/icon.png');
    if (icon.existsSync()) {
      final bytes = icon.readAsBytesSync();
      if (bytes.length > 512 * 1024) {
        stderr.writeln('$id: icon.png must be ≤ 512 KB');
        failed = true;
      }
      m['iconUrl'] = '${base.replaceAll(RegExp(r'/+$'), '')}/modules/$id/icon.png';
      m['iconSha256'] = sha256Hex(bytes);
    } else {
      m.remove('iconUrl');
      m.remove('iconSha256');
    }
    final problems = validate(m);
    if (problems.isNotEmpty) {
      stderr.writeln('$id:\n  ${problems.join('\n  ')}');
      failed = true;
      continue;
    }
    sealed.add(await seal(m, key));
    print('✓ $id ${m['version']} (${m['releaseStatus']})');
  }
  if (failed) exit(1);
  final ids = sealed.map((m) => m['moduleId']).toList();
  if (ids.toSet().length != ids.length) {
    stderr.writeln('Duplicate moduleId');
    exit(1);
  }
  final doc = {'schemaVersion': schemaVersion, 'publishedAt': DateTime.now().toUtc().toIso8601String(), 'modules': sealed};
  File('catalog.json').writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(doc)}\n');
  print('Wrote catalog.json with ${sealed.length} module(s). Commit and push it.');
}
