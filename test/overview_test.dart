import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';

void main() {
  test('monthly spending includes only ordinary expenses inside local calendar bounds', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 90000);
    await db.account('Wallet', 0);
    final month = DateTime(2026, 11);
    await db.post('expense', 1201, 1, category: 1, date: month);
    await db.post(
      'expense',
      234,
      1,
      category: 1,
      date: DateTime(2026, 11, 30, 23, 59),
    );
    await db.post('expense', 400, 1, category: 2, date: month);
    await db.post('transfer', 5000, 1, destination: 2, date: month);
    await db.post('income', 20000, 1, category: 14, date: month);
    await db.post('expense', 300, 1, category: 2, date: DateTime(2026, 12));
    expect((await db.spending(month)).map((r) => r['spent']), [1435, 400]);
    await db.remove(2);
    expect((await db.spending(month)).map((r) => r['spent']), [400, 234]);
    expect(await db.spending(DateTime(2025)), isEmpty);
  });
  for (final v in [1, 2, 3]) {
    test(
      'v$v upgrade preserves ledger, appearance and foreign keys across restart',
      () async {
        final dir = await Directory.systemTemp.createTemp('paisaro-upgrade-');
        addTearDown(() => dir.delete(recursive: true));
        final file = File('${dir.path}/ledger.sqlite');
        var db = Ledger(NativeDatabase(file));
        await db.account('घर', 100000);
        await db.post('expense', 321, 1, category: 1);
        await db.customStatement('DROP INDEX event_cash_flow_period');
        await db.customStatement('DROP TABLE alerts');
        await db.customStatement('DROP TABLE installments');
        await db.customStatement('DROP TABLE loans');
        await db.customStatement('DROP VIEW iou_balances');
        await db.customStatement('DROP TABLE iou_payments');
        await db.customStatement('DROP TABLE ious');
        await db.customStatement('DROP TABLE budgets');
        await db.customStatement('DROP TABLE cards');
        await db.customStatement('DROP TABLE event_labels');
        await db.customStatement('DROP TABLE labels');
        for (final c in [
          'color',
          'icon',
          'archived',
          'is_default',
          'symbol',
          'tint',
          'artwork',
        ]) {
          await db.customStatement('ALTER TABLE categories DROP COLUMN $c');
        }
        for (final col in [
          'holder',
          'last_four',
          'currency',
          'accent',
          'icon',
          'color',
          if (v < 3) 'bank_id',
        ]) {
          await db.customStatement('ALTER TABLE accounts DROP COLUMN $col');
        }
        if (v == 1) {
          await db.customStatement('DROP INDEX single_default');
          for (final col in ['preferred', 'included', 'archived']) {
            await db.customStatement('ALTER TABLE accounts DROP COLUMN $col');
          }
        }
        await db.customStatement('PRAGMA user_version=$v');
        await db.close();
        db = Ledger(NativeDatabase(file));
        expect(
          (await db.rows('SELECT SUM(delta) n FROM entries')).single['n'],
          99679,
        );
        expect(await db.rows('PRAGMA foreign_key_check'), isEmpty);
        await db.updateAccount(
          1,
          'घर',
          archived: false,
          included: true,
          preferred: true,
          icon: 3,
          color: 2,
        );
        await db.close();
        db = Ledger(NativeDatabase(file));
        addTearDown(db.close);
        final row = (await db.rows('SELECT * FROM accounts')).single;
        expect([row['name'], row['icon'], row['color']], ['घर', 3, 2]);
      },
    );
  }
}
