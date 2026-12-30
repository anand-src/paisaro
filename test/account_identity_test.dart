import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/backup.dart';

void main() {
  test(
    'eligible assets exclude archived, excluded, linked and credit accounts',
    () async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Bank', 100000);
      await db.account('Savings', 20000, kind: 'Savings');
      await db.account('Excluded', 50000, included: false);
      await db.account('Archived', 30000);
      await db.updateAccount(
        4,
        'Archived',
        archived: true,
        included: true,
        preferred: false,
      );
      await db.account('Debit', 0, kind: 'Debit', bankId: 1);
      await db.account('Credit', 8000, kind: 'Credit', creditLimit: 1000000);
      expect(await db.eligibleBalance(), 120000);
      await db.post('income', 500, 1, category: 14);
      await db.post('expense', 125, 5, category: 1);
      await db.post('transfer', 1000, 1, destination: 2);
      expect(await db.eligibleBalance(), 120375);
      expect((await db.history(account: 2)).single['kind'], 'transfer');
      await expectLater(db.deleteAccount(1), throwsStateError);
      await db.updateAccount(
        4,
        'Archived',
        archived: false,
        included: true,
        preferred: false,
      );
      expect(await db.eligibleBalance(), 150375);
    },
  );

  test('account identity saves atomically and never accepts full numbers or unsupported currency', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account(
      'Savings',
      1050,
      kind: 'Savings',
      holder: 'Anand',
      lastFour: '1234',
      color: 2,
      accent: 4,
      preferred: true,
    );
    final row = (await db.rows('SELECT * FROM accounts')).single;
    expect(
      [
        row['holder'],
        row['last_four'],
        row['currency'],
        row['icon'],
        row['color'],
        row['accent'],
      ],
      ['Anand', '1234', 'INR', 3, 2, 4],
    );
    await expectLater(
      db.account('Invalid', 0, lastFour: '1234567890123456'),
      throwsFormatException,
    );
    await expectLater(
      db.account('USD', 0, currency: 'USD'),
      throwsFormatException,
    );
    await expectLater(
      db.account('Invalid digits', 0, lastFour: 'abcd'),
      throwsFormatException,
    );
    expect((await db.rows('SELECT * FROM accounts')).length, 1);
    await db.updateAccount(
      1,
      'Renamed',
      archived: false,
      included: false,
      preferred: true,
      holder: 'Updated holder',
      lastFour: '4321',
      accent: 1,
    );
    expect(await db.eligibleBalance(), 0);
    final snapshot11 = await snapshot(db);
    final copy = Ledger(NativeDatabase.memory());
    addTearDown(copy.close);
    await restoreSnapshot(copy, snapshot11);
    expect(
      (await copy.rows('SELECT last_four FROM accounts')).single['last_four'],
      '4321',
    );
    final snapshot10 = await snapshot(db);
    snapshot10['schema'] = 10;
    for (final account in (snapshot10['tables'] as Map)['accounts'] as List) {
      for (final key in ['holder', 'last_four', 'currency', 'accent']) {
        (account as Map).remove(key);
      }
    }
    await restoreSnapshot(copy, snapshot10);
    final restored = (await copy.rows('SELECT * FROM accounts')).single;
    expect(
      [
        restored['holder'],
        restored['last_four'],
        restored['currency'],
        restored['accent'],
      ],
      ['', '', 'INR', 0],
    );
    expect(
      (await copy.rows('SELECT SUM(delta) total FROM entries')).single['total'],
      1050,
    );
  });

  test(
    'v10 additive migration preserves financial records and preferences',
    () async {
      final dir = await Directory.systemTemp.createTemp('paisaro-v11-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/book.sqlite');
      var db = Ledger(NativeDatabase(file));
      await db.account('Legacy bank', 10000);
      await db.post('expense', 125, 1, category: 1);
      await db.setting('language', 'hi');
      await db.close();
      db = Ledger(
        NativeDatabase(
          file,
          setup: (raw) {
            for (final column in [
              'holder',
              'last_four',
              'currency',
              'accent',
            ]) {
              raw.execute('ALTER TABLE accounts DROP COLUMN $column');
            }
            for (final table in ['categories', 'labels']) {
              for (final column in ['symbol', 'tint', 'artwork']) {
                raw.execute('ALTER TABLE $table DROP COLUMN $column');
              }
            }
            raw.execute('ALTER TABLE categories DROP COLUMN is_default');
            raw.execute('DROP INDEX event_cash_flow_period');
            raw.execute('DROP TABLE budgets');
            raw.execute(
              'CREATE TABLE budgets(category INTEGER, month INTEGER,amount INTEGER,recurring INTEGER,PRIMARY KEY(category,month))',
            );
            raw.execute('PRAGMA user_version=10');
          },
        ),
      );
      addTearDown(db.close);
      final row = (await db.rows('SELECT * FROM accounts')).single;
      expect(
        [
          row['name'],
          row['holder'],
          row['last_four'],
          row['currency'],
          row['accent'],
        ],
        ['Legacy bank', '', '', 'INR', 0],
      );
      expect(await db.eligibleBalance(), 9875);
      expect((await db.history()).single['amount'], 125);
      expect(
        (await db.rows('SELECT value FROM settings WHERE key=\'language\''))
            .single['value'],
        'hi',
      );
      expect((await db.rows('PRAGMA user_version')).single.values.single, 12);
    },
  );
}
