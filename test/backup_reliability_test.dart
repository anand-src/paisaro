import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:paisaro/core/backup.dart';
import 'package:paisaro/core/backup_io.dart';
import 'package:paisaro/core/database.dart';

void main() {
  late Ledger db;
  setUp(() async {
    db = Ledger(NativeDatabase.memory());
    await db.account('Real fixture', 12345);
  });
  tearDown(() => db.close());
  test('checksum rejects valid JSON with changed financial values', () async {
    final bytes = await encodeBackup(await snapshot(db));
    final payload =
        jsonDecode(utf8.decode(bytes.sublist(13))) as Map<String, dynamic>;
    payload['tables']['accounts'][0]['name'] = 'Tampered';
    final changed = Uint8List.fromList([
      ...bytes.sublist(0, 13),
      ...utf8.encode(jsonEncode(payload)),
    ]);
    await expectLater(
      decodeBackup(changed),
      throwsA(
        isA<BackupException>().having((e) => e.code, 'code', 'integrity'),
      ),
    );
    expect(
      (await db.rows('SELECT name FROM accounts')).single['name'],
      'Real fixture',
    );
  });
  test('schema-four legacy envelope restores missing later tables', () async {
    final data = await snapshot(db);
    data['schema'] = 4;
    final tables = data['tables'] as Map;
    for (final table in [
      'labels',
      'event_labels',
      'cards',
      'budgets',
      'ious',
      'iou_payments',
      'loans',
      'installments',
      'alerts',
    ]) {
      tables.remove(table);
    }
    final bytes = Uint8List.fromList([
      ...ascii.encode('PAISARO1'),
      0,
      0,
      0,
      0,
      0,
      ...utf8.encode(jsonEncode(data)),
    ]);
    final legacy = await decodeBackup(bytes);
    expect(legacy.containsKey('integrity'), isFalse);
    await restoreSnapshot(db, legacy);
    expect(
      (await db.rows('SELECT SUM(delta) n FROM entries')).single['n'],
      12345,
    );
    expect(await db.rows('PRAGMA foreign_key_check'), isEmpty);
  });
  test(
    'unknown and malicious column names cannot modify destination',
    () async {
      for (final column in [
        'unknown_column',
        'name) VALUES (1); DROP TABLE accounts; --',
      ]) {
        final data = await snapshot(db);
        (data['tables']['accounts'][0] as Map)[column] = 'bad';
        await expectLater(
          restoreSnapshot(db, data),
          throwsA(isA<BackupException>()),
        );
        expect(
          (await db.rows('SELECT name FROM accounts')).single['name'],
          'Real fixture',
        );
      }
    },
  );
  test(
    'foreign key failure during staged validation preserves original ledger',
    () async {
      final data = await snapshot(db);
      data['tables']['loans'].add({
        'id': 1,
        'name': 'Broken',
        'lender': 'Fixture',
        'account': 999,
        'principal': 100,
        'rate': 0,
        'months': 1,
        'start': 0,
        'due_day': 1,
        'notes': '',
        'disbursement': null,
      });
      await expectLater(restoreSnapshot(db, data), throwsA(anything));
      expect(
        (await db.rows('SELECT SUM(delta) n FROM entries')).single['n'],
        12345,
      );
      expect(await db.rows('SELECT * FROM loans'), isEmpty);
    },
  );
  test('security settings are never exported', () async {
    await db.setting('lock_credential_v2', 'secret');
    await db.setting('backup_recovery_password', 'secret');
    await db.setting('appearance', 'dark');
    final data = await snapshot(db);
    final settings = data['tables']['settings'] as List;
    expect(settings.any((row) => '${row['key']}'.startsWith('lock_')), isFalse);
    expect(
      settings.any((row) => row['key'] == 'backup_recovery_password'),
      isFalse,
    );
    expect(settings.any((row) => row['key'] == 'appearance'), isTrue);
  });
  test('saved-document verification detects short writes, corruption and access failure', () async {
    final expected = Uint8List.fromList([1, 2, 3]);
    final uri = Uri.parse('content://fixture/backup');
    await verifyBackupWrite(
      uri,
      expected,
      read: (_) async => Uint8List.fromList([1, 2, 3]),
    );
    await expectLater(
      verifyBackupWrite(
        uri,
        expected,
        read: (_) async => Uint8List.fromList([1]),
      ),
      throwsA(
        isA<BackupException>().having((e) => e.code, 'code', 'incomplete'),
      ),
    );
    await expectLater(
      verifyBackupWrite(
        uri,
        expected,
        read: (_) async => Uint8List.fromList([1, 2, 4]),
      ),
      throwsA(
        isA<BackupException>().having((e) => e.code, 'code', 'integrity'),
      ),
    );
    await expectLater(
      verifyBackupWrite(
        uri,
        expected,
        read: (_) async => throw const BackupException('access'),
      ),
      throwsA(isA<BackupException>().having((e) => e.code, 'code', 'access')),
    );
  });
  test('unknown table and future reader requirement are explicit compatibility errors', () async {
    var data = await snapshot(db);
    data['tables']['unknown_future_entity'] = [];
    expect(
      () => validateSnapshot(data),
      throwsA(isA<BackupException>().having((e) => e.code, 'code', 'version')),
    );
    data = await snapshot(db);
    data['compatibility'] = {'application': 'paisaro', 'minReaderFormat': 2};
    expect(
      () => validateSnapshot(data),
      throwsA(isA<BackupException>().having((e) => e.code, 'code', 'version')),
    );
  });
  test(
    'failure after destination delete rolls back all original records',
    () async {
      final data = await snapshot(db);
      await db.customStatement(
        "CREATE TRIGGER fixture_write_failure BEFORE INSERT ON accounts BEGIN SELECT RAISE(ABORT, 'simulated interrupted restore'); END",
      );
      await expectLater(restoreSnapshot(db, data), throwsA(anything));
      expect(
        (await db.rows('SELECT name FROM accounts')).single['name'],
        'Real fixture',
      );
      expect(
        (await db.rows('SELECT SUM(delta) n FROM entries')).single['n'],
        12345,
      );
      expect(await db.rows('PRAGMA foreign_key_check'), isEmpty);
    },
  );
  test('fractional monetary database values cannot be silently rounded during restore', () async {
    final data = await snapshot(db);
    data['tables']['events'][0]['amount'] = 12345.5;
    await expectLater(
      restoreSnapshot(db, data),
      throwsA(isA<BackupException>()),
    );
    expect(
      (await db.rows('SELECT SUM(delta) n FROM entries')).single['n'],
      12345,
    );
  });
  test('protected recovery is encrypted, verified, readable and erased with its key', () async {
    final root = Platform.isWindows
        ? Directory('${Platform.environment['LOCALAPPDATA']}/Temp/opencode')
        : Directory.systemTemp;
    final folder = await root.createTemp('paisaro-recovery-test-');
    const bridge = MethodChannel('app.paisaro/device');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      bridge,
      (call) async => call.method == 'filesDirectory' ? folder.path : null,
    );
    addTearDown(() async {
      messenger.setMockMethodCallHandler(bridge, null);
      await folder.delete(recursive: true);
    });
    await saveProtectedRecovery(await snapshot(db));
    final bytes = await File('${folder.path}/recovery/latest.paisaro')
        .readAsBytes();
    expect(bytes[8], 1);
    expect(
      utf8.decode(bytes, allowMalformed: true),
      isNot(contains('Real fixture')),
    );
    final recovered = await readProtectedRecovery();
    expect(recovered['tables']['accounts'][0]['name'], 'Real fixture');
    await saveProtectedRecovery(await snapshot(db));
    await discardProtectedRecovery();
    expect(
      await File('${folder.path}/recovery/latest.paisaro').exists(),
      isFalse,
    );
    await expectLater(readProtectedRecovery(), throwsA(isA<BackupException>()));
  });
}
