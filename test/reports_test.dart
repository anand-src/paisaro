import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';

void main() {
  test(
    'weekly, instrument and category reports reconcile at month boundaries',
    () async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Bank', 100000);
      await db.account('UPI', 0, kind: 'UPI', bankId: 1);
      final date = DateTime(2026, 11, 1);
      await db.post('expense', 100, 2, category: 1, date: date);
      await db.post('income', 900, 1, category: 14, date: date);
      final week = (await db.report(
        'week',
        date,
        DateTime(2026, 12),
        account: 1,
      )).single;
      expect(week, {'bucket': '2026-10-26', 'income': 900, 'expense': 100});
      expect(
        await db.report('category', date, DateTime(2026, 12)),
        hasLength(2),
      );
      expect(
        await db.report('account', DateTime(2026, 12), DateTime(2027)),
        isEmpty,
      );
    },
  );
}
