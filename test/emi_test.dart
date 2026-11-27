import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/emi.dart';

void main() {
  test(
    'EMI reconciles zero and nonzero interest with a final paise adjustment',
    () {
      final zero = schedule(10000, 0, 3);
      expect(zero.map((p) => p.principal), [3333, 3333, 3334]);
      final plan = schedule(10000000, 1200, 12);
      expect(plan.first.interest, 100000);
      expect(plan.first.principal + plan.first.interest, 888488);
      expect(plan.fold<int>(0, (sum, p) => sum + p.principal), 10000000);
    },
  );
  test('existing loan, due date clamping, split ledger and duplicate payment protection', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 20000000);
    await db.createLoan(
      'Study',
      'Lender',
      1,
      10000000,
      1200,
      12,
      DateTime(2024, 1, 31),
      31,
      true,
      '',
    );
    final first = (await db.rows('SELECT * FROM installments WHERE number=1'))
        .single;
    expect(
      DateTime.fromMillisecondsSinceEpoch(first['due']),
      DateTime(2024, 2, 29),
    );
    expect(await db.history(), isEmpty);
    await db.payInstallment(1, 1, 1, DateTime(2024, 2, 29));
    expect((await db.spending(DateTime(2024, 2))).single['spent'], 100000);
    await expectLater(
      db.payInstallment(1, 1, 1, DateTime.now()),
      throwsFormatException,
    );
    expect(await db.history(), hasLength(2));
  });
}
