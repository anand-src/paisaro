import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/backup.dart';
import 'package:paisaro/core/database.dart';

Future<Ledger> seededLedger() async {
  final db = Ledger(NativeDatabase.memory());
  await db.account('Bank', 100000);
  await db.account('Cash', 0);
  await db.post('expense', 15050, 1, category: 1, note: 'Lunch');
  await db.post('income', 250000, 1, category: 14, note: 'Salary');
  await db.post('transfer', 10000, 1, destination: 2);
  return db;
}

Future<int> net(Ledger db) async =>
    (await db.rows('SELECT COALESCE(SUM(delta),0) n FROM entries')).single['n']
        as int;

Future<int> balance(Ledger db, int account) async =>
    (await db.query(
          'SELECT COALESCE(SUM(delta),0) n FROM entries WHERE account=?',
          [account],
        )).single['n']
        as int;

void main() {
  test(
    'plain backup round-trips every table and restores atomically',
    () async {
      final source = await seededLedger();
      addTearDown(source.close);
      final data = await snapshot(source);
      final counts = (data['tables'] as Map).map(
        (key, value) => MapEntry(key, (value as List).length),
      );
      expect(counts['accounts'], 2);
      expect(counts['categories'], 20);
      expect(counts['events'], 4);
      expect(counts['entries'], 5);
      expect(data['schema'], 11);
      expect(data['format'], backupFormat);

      final bytes = await encodeBackup(data);
      expect(String.fromCharCodes(bytes.sublist(0, 8)), 'PAISARO1');

      final preview = validateSnapshot(await decodeBackup(bytes));
      expect(preview.total, counts.values.fold<int>(0, (sum, n) => sum + n));
      expect(preview.netPaise, await net(source));

      final target = Ledger(NativeDatabase.memory());
      addTearDown(target.close);
      await target.account('Old account', 50000);
      await target.post('expense', 999, 1, category: 1, note: 'Old record');
      await restoreSnapshot(target, await decodeBackup(bytes));

      expect(await target.rows('SELECT name FROM accounts ORDER BY name'), [
        {'name': 'Bank'},
        {'name': 'Cash'},
      ]);
      expect(await net(target), await net(source));
      expect(await balance(target, 1), 324950);
      expect(await balance(target, 2), 10000);
      expect(
        (await target.rows('SELECT COUNT(*) n FROM events')).single['n'],
        4,
      );
    },
  );

  test(
    'encrypted backup requires the exact password and rejects tampering',
    () async {
      final db = await seededLedger();
      addTearDown(db.close);
      final bytes = await encodeBackup(
        await snapshot(db),
        password: 'correct horse battery',
      );
      expect(bytes[8], 1);

      final restored = await decodeBackup(
        bytes,
        password: 'correct horse battery',
      );
      expect(validateSnapshot(restored).counts['events'], 4);

      await expectLater(
        decodeBackup(bytes, password: 'wrong password'),
        throwsA(
          isA<BackupException>().having((e) => e.code, 'code', 'password'),
        ),
      );
      await expectLater(
        decodeBackup(bytes),
        throwsA(
          isA<BackupException>().having((e) => e.code, 'code', 'password'),
        ),
      );

      final tampered = Uint8List.fromList(bytes);
      tampered[tampered.length - 5] ^= 0x40;
      await expectLater(
        decodeBackup(tampered, password: 'correct horse battery'),
        throwsA(isA<BackupException>()),
      );

      await expectLater(
        decodeBackup(Uint8List.fromList([1, 2, 3, 4])),
        throwsA(isA<BackupException>().having((e) => e.code, 'code', 'format')),
      );

      final random = Uint8List.fromList(List<int>.generate(64, (i) => i * 3));
      await expectLater(
        decodeBackup(random),
        throwsA(isA<BackupException>().having((e) => e.code, 'code', 'format')),
      );
    },
  );

  test(
    'invalid backups and wrong passwords never modify existing data',
    () async {
      final source = await seededLedger();
      addTearDown(source.close);
      final data = await snapshot(source);
      final target = Ledger(NativeDatabase.memory());
      addTearDown(target.close);
      await target.account('Keep me', 777);

      final broken = Map<String, dynamic>.from(data);
      final tables = Map<String, dynamic>.from(broken['tables'] as Map);
      final entries = [
        for (final row in tables['entries'] as List)
          Map<String, dynamic>.from(row as Map),
      ];
      entries.first['account'] = 9999;
      tables['entries'] = entries;
      broken['tables'] = tables;

      await expectLater(
        restoreSnapshot(target, broken),
        throwsA(isA<BackupException>()),
      );
      expect(await target.rows('SELECT name FROM accounts'), [
        {'name': 'Keep me'},
      ]);
      expect(await balance(target, 1), 777);
    },
  );

  test(
    'lending and loan records survive a restore with valid references',
    () async {
      final source = await seededLedger();
      addTearDown(source.close);
      final date = DateTime(2026, 11, 1);
      await source.createIou('Ravi', 20000, 1, true, date, due: date);
      await source.repayIou(5, 5000, 1, date);
      await source.createLoan(
        'Car',
        'Bank',
        1,
        120000,
        1100,
        12,
        date,
        5,
        true,
        '',
      );
      final data = await snapshot(source);
      final bytes = await encodeBackup(data, password: 'paisaro');

      final target = Ledger(NativeDatabase.memory());
      addTearDown(target.close);
      await restoreSnapshot(
        target,
        await decodeBackup(bytes, password: 'paisaro'),
      );

      expect(
        (await target.rows('SELECT person,remaining FROM iou_balances')).single,
        {'person': 'Ravi', 'remaining': 15000},
      );
      expect((await target.rows('SELECT name,principal FROM loans')).single, {
        'name': 'Car',
        'principal': 120000,
      });
      expect(
        (await target.rows('SELECT COUNT(*) n FROM installments')).single['n'],
        12,
      );
    },
  );

  test(
    'erase all data clears records and restores default categories',
    () async {
      final db = await seededLedger();
      addTearDown(db.close);
      await eraseEverything(db);
      expect((await db.rows('SELECT COUNT(*) n FROM events')).single['n'], 0);
      expect((await db.rows('SELECT COUNT(*) n FROM accounts')).single['n'], 0);
      expect(
        (await db.rows('SELECT COUNT(*) n FROM categories')).single['n'],
        20,
      );
      expect(
        (await db.rows(
          "SELECT COUNT(*) n FROM categories WHERE kind='expense'",
        )).single['n'],
        13,
      );
      expect(
        (await db.rows("SELECT COUNT(*) n FROM categories WHERE kind='income'"))
            .single['n'],
        7,
      );
    },
  );
}
