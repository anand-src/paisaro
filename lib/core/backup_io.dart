import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'backup.dart';
import 'lock_crypto.dart';

const _documents = MethodChannel('app.paisaro/device');
Future<Uint8List> readBackupDocument(Uri uri) async {
  try {
    final bytes = uri.scheme == 'content'
        ? await _documents.invokeMethod<Uint8List>('readDocument', {
            'uri': uri.toString(),
          })
        : await File.fromUri(uri).readAsBytes();
    if (bytes == null || bytes.isEmpty) {
      throw const BackupException('incomplete');
    }
    return bytes;
  } on BackupException {
    rethrow;
  } catch (_) {
    throw const BackupException('access');
  }
}

Future<void> verifyBackupWrite(
  Uri uri,
  Uint8List expected, {
  Future<Uint8List> Function(Uri) read = readBackupDocument,
}) async {
  final actual = await read(uri);
  if (actual.length != expected.length) {
    throw const BackupException('incomplete');
  }
  var diff = 0;
  for (var i = 0; i < actual.length; i++) {
    diff |= actual[i] ^ expected[i];
  }
  if (diff != 0) throw const BackupException('integrity');
}

/// Encrypted, app-private, flushed recovery copy. Its random secret stays in
/// device secure storage, never in exported financial settings.
Future<void> saveProtectedRecovery(Map<String, dynamic> data) async {
  const storage = FlutterSecureStorage();
  var key = await storage.read(key: 'backup_recovery_password');
  if (key == null) {
    key = newSalt();
    await storage.write(key: 'backup_recovery_password', value: key);
  }
  final directory = await _documents.invokeMethod<String>('filesDirectory');
  if (directory == null) throw const BackupException('recovery');
  final folder = Directory('$directory/recovery');
  await folder.create(recursive: true);
  final bytes = await encodeBackup(data, password: key);
  final temporary = File('${folder.path}/pending.paisaro');
  await temporary.writeAsBytes(bytes, flush: true);
  await verifyBackupWrite(temporary.uri, bytes);
  final target = File('${folder.path}/latest.paisaro');
  await temporary.rename(target.path);
}

Future<Map<String, dynamic>> readProtectedRecovery() async {
  try {
    const storage = FlutterSecureStorage();
    final password = await storage.read(key: 'backup_recovery_password');
    final directory = await _documents.invokeMethod<String>('filesDirectory');
    if (password == null || directory == null) {
      throw const BackupException('recovery');
    }
    final bytes = await readBackupDocument(
      File('$directory/recovery/latest.paisaro').uri,
    );
    return await decodeBackup(bytes, password: password);
  } catch (_) {
    throw const BackupException('recovery');
  }
}

/// Erase-all-data invalidates the device-bound recovery key too. Remaining
/// ciphertext is not a recoverable copy of records the user requested erased.
Future<void> discardProtectedRecovery() async {
  const storage = FlutterSecureStorage();
  await storage.delete(key: 'backup_recovery_password');
  final directory = await _documents.invokeMethod<String>('filesDirectory');
  if (directory == null) return;
  for (final name in ['latest.paisaro', 'pending.paisaro']) {
    final file = File('$directory/recovery/$name');
    if (await file.exists()) await file.delete();
  }
}
