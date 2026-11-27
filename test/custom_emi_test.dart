import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/emi.dart';
import 'package:paisaro/core/backup.dart';
import 'package:paisaro/core/health.dart';

void main() {
  test('zero-interest custom EMI changes term and final payment exactly', () {
    final plan = schedule(100000, 0, 12, customEmi: 30000);
    expect(plan.map((i) => i.principal).toList(), [30000, 30000, 30000, 10000]);
    expect(plan.every((i) => i.interest == 0), isTrue);
  });
  test('custom EMI preserves principal and rounded monthly interest', () {
    final plan = schedule(1000000, 1200, 12, customEmi: 100000);
    expect(plan.first.interest, 10000);
    expect(plan.first.principal, 90000);
    expect(plan.fold<int>(0, (sum, i) => sum + i.principal), 1000000);
    expect(plan.last.principal + plan.last.interest, lessThanOrEqualTo(100000));
    expect(plan.length, 11);
  });
  test(
    'invalid and non-amortizing custom EMI cannot create a balloon silently',
    () {
      for (final amount in [-1, 0, 10000]) {
        expect(
          () => schedule(1000000, 1200, 12, customEmi: amount),
          throwsFormatException,
        );
      }
      expect(
        () => schedule(1000000, 0, 12, customEmi: 1),
        throwsFormatException,
      );
    },
  );
  test('custom EMI loan preserves schema, original terms and exact account postings through backup', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Fixture', 0);
    await db.createLoan(
      'Custom',
      'Fixture lender',
      1,
      100000,
      0,
      12,
      DateTime(2026),
      5,
      false,
      'Original note',
      customEmi: 30000,
    );
    final loan = (await db.rows('SELECT * FROM loans')).single;
    expect(loan['principal'], 100000);
    expect(loan['months'], 12);
    expect(loan['rate'], 0);
    expect(db.schemaVersion, 11);
    expect(await checkHealth(db), isEmpty);
    expect(
      (await db.rows('SELECT COUNT(*) n FROM installments')).single['n'],
      4,
    );
    await db.payInstallment(1, 1, 1, DateTime(2026, 2));
    expect(
      (await db.rows('SELECT SUM(delta) n FROM entries')).single['n'],
      70000,
    );
    final data = await decodeBackup(await encodeBackup(await snapshot(db)));
    await restoreSnapshot(db, data);
    expect(
      (await db.rows('SELECT SUM(delta) n FROM entries')).single['n'],
      70000,
    );
    expect(
      (await db.rows(
        'SELECT SUM(principal) n FROM installments WHERE paid IS NULL',
      )).single['n'],
      70000,
    );
  });
}
