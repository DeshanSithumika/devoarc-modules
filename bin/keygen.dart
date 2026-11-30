// Copyright (c) 2026 DevoArc. All rights reserved.
// Proprietary and confidential. See LICENSE. Copying or commercial use without permission is prohibited.
// Creates the Ed25519 key pair that signs the module catalogue. Run ONCE.
//   dart run bin/keygen.dart [path-for-private-key]   (default: ~/.devoarc/module_signing.key)
//
// Private key: keep it out of git (store it in a password manager, and as the GitHub Actions
// secret DEVOARC_SIGNING_KEY if CI publishes). Anyone with it can publish modules to every app.
// Public key: written to keys/public_key.txt and built into the app with
//   --dart-define=DEVOARC_MANIFEST_PUBKEY=<value>
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';

Future<void> main(List<String> args) async {
  final home = Platform.environment['HOME'] ?? '.';
  final out = File(args.isNotEmpty ? args.first : '$home/.devoarc/module_signing.key');
  if (out.existsSync()) {
    stderr.writeln('${out.path} already exists. Refusing to overwrite a signing key.');
    exit(1);
  }
  final kp = await Ed25519().newKeyPair();
  final seed = base64Encode(await kp.extractPrivateKeyBytes());
  final pub = base64Encode((await kp.extractPublicKey()).bytes);
  out.parent.createSync(recursive: true);
  out.writeAsStringSync('$seed\n');
  if (!Platform.isWindows) await Process.run('chmod', ['600', out.path]);
  File('keys/public_key.txt').writeAsStringSync('$pub\n');
  print('Private key: ${out.path}  (chmod 600; never commit it)');
  print('Public key : keys/public_key.txt');
  print('App build  : --dart-define=DEVOARC_MANIFEST_PUBKEY=$pub');
}
