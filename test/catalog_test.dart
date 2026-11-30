// Copyright (c) 2026 DevoArc. All rights reserved.
// Proprietary and confidential. See LICENSE. Copying or commercial use without permission is prohibited.
import 'package:cryptography/cryptography.dart';
import 'package:devoarc_modules/catalog.dart';
import 'package:test/test.dart';
import 'dart:convert';

Map<String, Object?> sample() => {
      'moduleId': 'devoarc.sample',
      'productId': 'p',
      'name': 'Sample',
      'category': 'Test',
      'tagline': 't',
      'description': 'd',
      'version': '1.0.0',
      'minimumCoreVersion': '1.0.0',
      'supportedPlatforms': ['android', 'ios'],
      'supportedDeviceModels': ['M'],
      'releaseStatus': 'RELEASED',
      'commands': [
        {
          'name': 'SET',
          'params': [
            {'name': 'val', 'type': 'integer', 'min': 0, 'max': 5}
          ]
        }
      ],
    };

void main() {
  late SimpleKeyPair kp;
  late String pub;
  setUpAll(() async {
    kp = await Ed25519().newKeyPair();
    pub = base64Encode((await kp.extractPublicKey()).bytes);
  });

  test('seal → verify round-trips', () async {
    final m = await seal(sample(), kp);
    expect(await verifyManifest(m, pub), isTrue);
  });

  test('any change breaks the signature', () async {
    final m = await seal(sample(), kp);
    expect(await verifyManifest({...m, 'version': '1.0.1'}, pub), isFalse);
    expect(await verifyManifest({...m, 'checksum': checksumOf({...m, 'version': '9.9.9'}), 'version': '9.9.9'}, pub), isFalse);
  });

  test('a different key is rejected', () async {
    final other = await Ed25519().newKeyPair();
    final m = await seal(sample(), other);
    expect(await verifyManifest(m, pub), isFalse);
  });

  test('canonical JSON ignores key order (matches the app)', () {
    expect(canonicalJson({'b': 1, 'a': {'y': 2, 'x': 1}}), '{"a":{"x":1,"y":2},"b":1}');
  });

  test('validation catches schema problems', () {
    expect(validate(sample()), isEmpty);
    expect(validate({...sample(), 'version': '1.0'}), isNotEmpty);
    expect(validate({...sample(), 'moduleId': 'Bad Id'}), isNotEmpty);
    expect(validate({...sample(), 'releaseStatus': 'LIVE'}), isNotEmpty);
    expect(validate({...sample(), 'accentColor': 'teal'}), isNotEmpty);
    expect(
        validate({
          ...sample(),
          'commands': [
            {
              'name': 'X',
              'params': [
                {'name': 'v', 'type': 'float'}
              ]
            }
          ]
        }),
        isNotEmpty);
  });
}
