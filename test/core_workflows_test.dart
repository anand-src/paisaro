import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';

void main() {
  test('linked UPI and debit instruments share bank ledger and preserve account history', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 100000);
    await db.account('UPI', 0, kind: 'UPI', bankId: 1);
    await db.account('Debit', 0, kind: 'Debit', bankId: 1);
    await db.account('Cash', 0);
    await db.post('expense', 250, 2, category: 1);
    await db.post('transfer', 100, 4, destination: 3);
    await expectLater(
      db.post('transfer', 10, 2, destination: 3),
      throwsFormatException,
    );
    expect(
      (await db.rows('SELECT SUM(delta) n FROM entries WHERE account=1'))
          .single['n'],
      99850,
    );
    expect(await db.history(account: 1), hasLength(2));
    expect(await db.history(account: 2), hasLength(1));
    expect(
      (await db.rows('SELECT SUM(delta) n FROM entries')).single['n'],
      99750,
    );
    await expectLater(db.deleteAccount(2), throwsA(anything));
    await expectLater(
      db.account('Invalid', 10, kind: 'UPI', bankId: 1),
      throwsFormatException,
    );
  });
  test(
    'version one migration preserves rows, balances and preferences',
    () async {
      final dir = await Directory.systemTemp.createTemp('paisaro-migration-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/ledger.db');
      final db = Ledger(
        NativeDatabase(
          file,
          setup: (raw) {
            raw.execute("""
      CREATE TABLE accounts(id INTEGER PRIMARY KEY,name TEXT NOT NULL UNIQUE,kind TEXT NOT NULL);
      CREATE TABLE categories(id INTEGER PRIMARY KEY,name TEXT,kind TEXT);
      CREATE TABLE events(id INTEGER PRIMARY KEY,kind TEXT,source INTEGER,destination INTEGER,category INTEGER,amount INTEGER,stamp INTEGER,note TEXT);
      CREATE TABLE entries(event INTEGER,account INTEGER,delta INTEGER);
      CREATE TABLE settings(key TEXT PRIMARY KEY,value TEXT);
      INSERT INTO accounts VALUES(37,'Legacy','Cash');
      INSERT INTO entries VALUES(9,37,12345);
      INSERT INTO settings VALUES('language','hi');
      PRAGMA user_version=1;
    """);
          },
        ),
      );
      addTearDown(db.close);
      final a = (await db.rows('SELECT * FROM accounts')).single;
      expect(
        [a['id'], a['preferred'], a['archived'], a['included']],
        [37, 1, 0, 1],
      );
      expect(
        (await db.rows('SELECT delta FROM entries')).single['delta'],
        12345,
      );
      expect((await db.rows('PRAGMA user_version')).single.values.single, 12);
      expect(
        (await db.rows('SELECT value FROM settings')).single['value'],
        'hi',
      );
    },
  );
  test(
    'account controls and combined history filters preserve transfers',
    () async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Bank', 100000);
      await db.account('Cash', 0);
      final day = DateTime(2026, 2, 1);
      await db.post(
        'transfer',
        3000,
        1,
        destination: 2,
        note: 'Lunch',
        date: day,
      );
      await db.post('expense', 500, 2, category: 1, date: day);
      expect(
        (await db.history(
          query: '30.00',
          kind: 'transfer',
          account: 2,
          start: day,
          end: DateTime(2026, 2, 2),
        )).length,
        1,
      );
      expect(await db.history(query: 'lunch', category: 1), isEmpty);
      expect(await db.history(start: DateTime(2026, 2, 2)), isEmpty);
      await db.updateAccount(
        1,
        'Salary Bank',
        archived: true,
        included: false,
        preferred: false,
      );
      expect(
        (await db.rows('SELECT id FROM accounts WHERE preferred=1'))
            .single['id'],
        2,
      );
      expect(
        (await db.rows(
          'SELECT SUM(delta) n FROM entries JOIN accounts ON account=id WHERE included=1',
        )).single['n'],
        2500,
      );
      await expectLater(db.deleteAccount(1), throwsA(anything));
      await expectLater(
        db.post('expense', 1, 1, category: 1),
        throwsFormatException,
      );
      expect(await db.history(query: 'Salary Bank'), hasLength(1));
      await db.account('Unused', 0);
      await db.deleteAccount(3);
      expect(await db.rows('SELECT * FROM accounts'), hasLength(2));
    },
  );
}
