import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/budgets.dart';
import 'package:paisaro/core/database.dart';

void main() {
  test('budget thresholds, rollover and ledger edits reconcile', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    final day = DateTime(2026, 11, 30);
    await db.account('Cash', 0);
    await db.setBudget(1, day, 500000, true);
    await db.post('expense', 400000, 1, category: 1, date: day);
    Future<BudgetMetrics> read() async {
      final r = (await db.budgets(day)).single;
      return BudgetMetrics(r['amount'], r['spent'], day, day);
    }

    expect((await read()).status, 1);
    expect((await read()).daily, 100000);
    await db.post('expense', 500000, 1, category: 1, date: day, edit: 1);
    expect((await read()).status, 2);
    expect((await read()).daily, 0);
    await db.remove(1);
    expect((await read()).spent, 0);
    expect((await db.budgets(DateTime(2026, 12))).single['amount'], 500000);
    expect(await db.budgets(DateTime(2026, 10)), isEmpty);
  });
}
