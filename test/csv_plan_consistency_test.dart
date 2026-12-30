import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/csv_io.dart';
import 'package:paisaro/core/database.dart';

/// The preview must never promise rows that the atomic import would reject.
void main() {
  test('plan flags rows that post would reject', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 100000);
    await db.account('Card', 0, kind: 'Credit', creditLimit: 500000);
    await db.customStatement('UPDATE categories SET archived=1 WHERE id=1');

    final table = CsvTable(
      ['Date', 'Type', 'Amount', 'Account', 'Destination', 'Category', 'Note'],
      [
        ['2026-01-05', 'income', '100.00', 'Card', '', 'Salary', 'income to card'],
        ['2026-01-05', 'expense', '100.00', 'Bank', '', 'Food & Dining', 'archived category'],
        ['2026-01-05', 'transfer', '100.00', 'Bank', 'Card', '', 'over card limit'],
        ['2026-01-05', 'transfer', '100.00', 'Card', 'Bank', '', 'from card'],
        ['2026-01-05', 'expense', '100.00', 'Bank', '', 'Transport', 'valid'],
      ],
    );
    final plan = await planCsv(db, table, CsvColumnMap.detect(table.headers));
    expect(plan.valid.map((r) => r.note), ['valid']);
    expect(
      plan.invalid.map((issue) => issue.row),
      containsAll([2, 3, 4, 5]),
    );
  });
}
