import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/report_data.dart';
import 'package:paisaro/core/database.dart';

void main() {
  test(
    'year boundary retains one paise and excludes internal transfers',
    () async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Synthetic bank', 10001);
      await db.account('Synthetic cash', 0, kind: 'Cash');
      final dec = DateTime(2025, 12, 31, 23, 59);
      final jan = DateTime(2026);
      await db.post('income', 12345, 1, category: 14, date: dec);
      await db.post('transfer', 2001, 1, destination: 2, date: dec);
      await db.post('expense', 101, 2, category: 1, date: dec);
      await db.post('expense', 1, 2, category: 1, date: jan);
      final prior = await loadReportSnapshot(db, 'month', DateTime(2025), jan);
      expect([prior.income, prior.expense, prior.count], [12345, 101, 2]);
      final next = await loadReportSnapshot(db, 'day', jan, DateTime(2026, 2));
      expect([next.income, next.expense, next.count], [0, 1, 1]);
      final both = await loadReportSnapshot(
        db,
        'month',
        DateTime(2025, 12),
        DateTime(2026, 2),
      );
      expect(both.income - both.expense, 12243);
    },
  );
}
