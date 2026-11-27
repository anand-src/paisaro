import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

const pinMinLength = 4;
const pinMaxLength = 6;

bool validPin(String pin) =>
    RegExp('^\\d{$pinMinLength,$pinMaxLength}\$').hasMatch(pin);

String newSalt() {
  final random = Random.secure();
  return base64Encode(List<int>.generate(16, (_) => random.nextInt(256)));
}

/// PBKDF2-HMAC-SHA256 over the PIN. Only the salt and hash are stored in the
/// platform keystore; the PIN itself is never persisted.
Future<String> hashPin(String pin, String salt) async {
  final key =
      await Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: 120000,
        bits: 256,
      ).deriveKey(
        secretKey: SecretKey(utf8.encode(pin)),
        nonce: base64Decode(salt),
      );
  return base64Encode(await key.extractBytes());
}

Future<bool> verifyPin(String pin, String salt, String hash) async {
  final candidate = await hashPin(pin, salt);
  return constantTimeEquals(candidate, hash);
}

bool constantTimeEquals(String a, String b) {
  if (a.length != b.length) return false;
  var difference = 0;
  for (var i = 0; i < a.length; i++) {
    difference |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return difference == 0;
}
