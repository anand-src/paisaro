import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/lock_crypto.dart';

/// PERF-04: the derivation moved to a background isolate. The stored PIN hash
/// must stay byte-identical, so an existing PIN still unlocks after the update.
void main() {
  test('isolated PIN derivation matches the synchronous parameters', () async {
    const salt = 'c2FsdHNhbHRzYWx0c2FsdA==';
    final key = await Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: 120000,
      bits: 256,
    ).deriveKey(
      secretKey: SecretKey(utf8.encode('1234')),
      nonce: base64Decode(salt),
    );
    final direct = base64Encode(await key.extractBytes());
    expect(await hashPin('1234', salt), direct);
    expect(await verifyPin('1234', salt, direct), isTrue);
    expect(await verifyPin('4321', salt, direct), isFalse);
  });

  test('the derivation is independent of the calling isolate', () async {
    final salt = newSalt();
    final first = await hashPin('9876', salt);
    final second = await hashPin('9876', salt);
    expect(first, second);
    expect(await verifyPin('9876', salt, first), isTrue);
  });
}
