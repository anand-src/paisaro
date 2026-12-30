import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/backup.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/finance_insights.dart';

void main() {
  test(
    'credit liability, transfers and excluded assets retain separate scopes',
    () async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Bank', 556800);
      await db.account('Credit', 20000, kind: 'Credit', creditLimit: 100000);
      await db.account('Excluded cash', 90000, kind: 'Cash', included: false);
      await db.account('Archived cash', 40000, kind: 'Cash');
      await db.updateAccount(
        4,
        'Archived cash',
        archived: true,
        included: true,
        preferred: false,
      );
      await db.post('expense', 5000, 2, category: 1);
      await db.post('transfer', 5000, 1, destination: 2);
      final rows = await db.accountBalances(DateTime.now());
      expect(rows.singleWhere((r) => r['id'] == 2)['balance'], -20000);
      expect(await db.eligibleBalance(), 551800);
      expect(
        await db.accountCashFlow(
          rows.singleWhere((r) => r['id'] == 1),
          DateTime.now(),
        ),
        (0, 0),
      );
      expect(await db.monthlyCashFlow(DateTime.now()), (0, 5000));
      await expectLater(
        db.post('transfer', 20001, 1, destination: 2),
        throwsFormatException,
      );
      expect(await db.eligibleBalance(), 551800);
    },
  );

  test(
    'dated balance agrees across linked cards, ledger and history',
    () async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      final now = DateTime.now();
      await db.account('Bank', 556800);
      await db.account('UPI', 0, kind: 'UPI', bankId: 1);
      await db.account('Debit', 0, kind: 'Debit', bankId: 1);
      await db.post('expense', 250000, 2, category: 1);
      final id = (await db.history(account: 2)).single['id'] as int;
      Future<void> check(int paise) async {
        expect(await db.eligibleBalance(now), paise);
        final rows = await db.accountBalances(now);
        for (final row in rows.take(3)) {
          expect(row['balance'], paise);
          expect((await db.accountBalanceHistory(row, now)).last.paise, paise);
        }
        expect((await db.allAccountsBalanceHistory(now)).last.paise, paise);
      }

      await check(306800);
      expect(await db.history(account: 3), isEmpty);
      await db.post(
        'income',
        4200,
        1,
        category: 14,
        date: DateTime(now.year, now.month, now.day + 1),
      );
      await check(306800);
      await db.post(
        'expense',
        10000,
        2,
        category: 1,
        edit: id,
        date: DateTime(now.year, now.month, now.day - 2),
      );
      await check(546800);
      await db.remove(id);
      await check(556800);
    },
  );

  test(
    'editing a rolled-forward budget preserves its id and persists',
    () async {
      final dir = await Directory.systemTemp.createTemp('paisaro-budget-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/budget.sqlite');
      var db = Ledger(NativeDatabase(file));
      final jan = DateTime(2026, 1), feb = DateTime(2026, 2);
      await db.saveBudget(
        category: 1,
        start: jan,
        amount: 50000,
        recurring: true,
      );
      final id = (await db.budgets(feb)).single['id'] as int;
      await db.account('Cash', 0);
      await db.post('expense', 35000, 1, category: 2, date: feb);
      await db.saveBudget(
        id: id,
        category: 2,
        start: feb,
        amount: 30000,
        recurring: false,
      );
      await db.saveBudget(
        category: 3,
        start: feb,
        amount: 100,
        recurring: false,
      );
      await expectLater(
        db.saveBudget(
          id: id,
          category: 3,
          start: feb,
          amount: 1000,
          recurring: true,
        ),
        throwsA(anything),
      );
      await expectLater(
        db.saveBudget(
          id: id,
          category: 2,
          start: feb,
          amount: 0,
          recurring: true,
        ),
        throwsFormatException,
      );
      await db.close();
      db = Ledger(NativeDatabase(file));
      addTearDown(db.close);
      expect(await db.budgets(jan), isEmpty);
      final r = (await db.budgets(feb)).singleWhere((r) => r['id'] == id);
      expect(r['amount'] - r['spent'], -5000);
      expect(await db.budgets(DateTime(2026, 3)), isEmpty);
    },
  );

  test('group artwork and transfer tags survive validated backup', () async {
    final db = Ledger(NativeDatabase.memory()),
        copy = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    addTearDown(copy.close);
    await db.account('Bank', 100000);
    await db.account('Cash', 0);
    final cat = await db.saveGroup(
      label: false,
      name: 'ATM',
      color: 0,
      kind: 'transfer',
    );
    final tag = await db.saveGroup(label: true, name: 'Trip', color: 0);
    const pixel =
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/l9sAAAAASUVORK5CYII=';
    for (final (table, id) in [('categories', cat), ('labels', tag)]) {
      await db.customStatement(
        'UPDATE $table SET artwork=?,symbol=8,tint=4278233600 WHERE id=?',
        [pixel, id],
      );
    }
    await db.post(
      'transfer',
      5000,
      1,
      destination: 2,
      category: cat,
      labels: {tag},
    );
    expect(await db.monthlyCashFlow(DateTime.now()), (0, 0));
    await expectLater(db.removeCategory(1), throwsStateError);
    await db.removeCategory(cat);
    final decoded = await decodeBackup(
      await encodeBackup(await snapshot(db), password: 'fixture'),
      password: 'fixture',
    );
    await restoreSnapshot(copy, decoded);
    expect((await snapshot(copy))['tables'], (await snapshot(db))['tables']);
    expect(
      (await copy.history(category: cat, label: tag)).single['amount'],
      5000,
    );
    expect(await copy.eligibleBalance(), 100000);
    final entries = (decoded['tables'] as Map)['entries'] as List;
    entries.first['delta'] = 1;
    await expectLater(
      restoreSnapshot(copy, decoded),
      throwsA(isA<BackupException>()),
    );
    expect(await copy.eligibleBalance(), 100000);
  });
}
