import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';

void main() {
  test(
    'lending and borrowing settle only by linked ledger repayments',
    () async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Cash', 1000000);
      final date = DateTime.now();
      await db.createIou('A', 200000, 1, true, date);
      await db.repayIou(2, 50000, 1, date);
      expect(
        (await db.rows('SELECT remaining FROM iou_balances'))
            .single['remaining'],
        150000,
      );
      await expectLater(db.repayIou(2, 150001, 1, date), throwsFormatException);
      await db.repayIou(2, 150000, 1, date);
      await db.createIou('B', 10000, 1, false, date);
      await db.repayIou(5, 10000, 1, date);
      expect(
        (await db.rows('SELECT SUM(delta) n FROM entries')).single['n'],
        1000000,
      );
      expect(await db.spending(date), isEmpty);
      await expectLater(db.remove(2), throwsA(anything));
      expect(
        await db.rows('SELECT id FROM iou_balances WHERE remaining!=0'),
        isEmpty,
      );
    },
  );
}
