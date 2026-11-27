import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/lock_crypto.dart';

void main() {
  test(
    'PIN hashing is salted, slow and verifies only the correct PIN',
    () async {
      expect(validPin('123'), isFalse);
      expect(validPin('1234'), isTrue);
      expect(validPin('123456'), isTrue);
      expect(validPin('1234567'), isFalse);
      expect(validPin('12a4'), isFalse);

      final salt = newSalt();
      final hash = await hashPin('1234', salt);
      expect(hash, isNot('1234'));
      expect(hash, isNot(await hashPin('1234', newSalt())));

      expect(await verifyPin('1234', salt, hash), isTrue);
      expect(await verifyPin('4321', salt, hash), isFalse);

      expect(constantTimeEquals(hash, hash), isTrue);
      expect(constantTimeEquals(hash, '${hash}x'), isFalse);
    },
  );

  test('new salts are unique and decodable', () {
    final first = newSalt();
    final second = newSalt();
    expect(first, isNot(second));
    expect(base64Decode(first), hasLength(16));
  });
}
