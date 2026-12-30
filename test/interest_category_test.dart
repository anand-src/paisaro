import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';

/// Regression coverage for the interest category used by `payInstallment`.
/// Category ids are not a stable contract: restored or long-lived databases
/// may have no category at id 12, or a custom category may occupy it.
void main() {
  Future<Ledger> ledger({int rate = 1200}) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 100000000);
    await db.createLoan(
      'Car loan',
      'Lender',
      1,
      10000000,
      rate,
      12,
      DateTime(2026, 1),
      5,
      true,
      '',
    );
    return db;
  }

  Future<Map<String, dynamic>> interestEvent(Ledger db, int number) async =>
      (await db.query(
        'SELECT e.* FROM installments i JOIN events e ON e.id=i.interest_event WHERE i.number=?',
        [number],
      )).single;

  Future<int?> categoryNamed(Ledger db, String name) async =>
      (await db.query(
        'SELECT id FROM categories WHERE name=? ORDER BY id',
        [name],
      )).firstOrNull?['id'] as int?;

  test('interest uses the semantic category when id 12 is a custom one', () async {
    final db = await ledger();
    await db.customStatement("UPDATE categories SET name='Pets' WHERE id=12");
    await db.payInstallment(1, 1, 1, DateTime(2026, 2, 5));
    final interest = await interestEvent(db, 1);
    final canonical = await categoryNamed(db, 'Loan Interest');
    expect(canonical, isNotNull);
    expect(interest['category'], canonical);
    expect(interest['category'], isNot(12));
  });

  test('interest payment still works when the legacy category is missing', () async {
    final db = await ledger();
    await db.customStatement('DELETE FROM categories WHERE id=12');
    await db.payInstallment(1, 1, 1, DateTime(2026, 2, 5));
    final interest = await interestEvent(db, 1);
    final canonical = await categoryNamed(db, 'Loan Interest');
    expect(canonical, isNotNull);
    expect(interest['category'], canonical);
    expect(interest['amount'], greaterThan(0));
  });

  test('an existing interest category is preserved after a rename', () async {
    final db = await ledger();
    await db.payInstallment(1, 1, 1, DateTime(2026, 2, 5));
    await db.customStatement(
      "UPDATE categories SET name='Bank Interest' WHERE id=(SELECT category FROM events WHERE id=(SELECT interest_event FROM installments WHERE number=1))",
    );
    await db.payInstallment(1, 2, 1, DateTime(2026, 3, 5));
    final interest = await interestEvent(db, 2);
    final renamed = await categoryNamed(db, 'Bank Interest');
    expect(renamed, isNotNull);
    expect(interest['category'], renamed);
  });

  test('zero-interest installments post no interest event or category', () async {
    final db = await ledger(rate: 0);
    await db.customStatement('DELETE FROM categories WHERE id=12');
    await db.payInstallment(1, 1, 1, DateTime(2026, 2, 5));
    final installment = (await db.query(
      'SELECT * FROM installments WHERE number=1',
    )).single;
    expect(installment['interest_event'], isNull);
    expect(await categoryNamed(db, 'Loan Interest'), isNull);
  });

  test('a failed interest posting rolls the whole payment back', () async {
    final db = await ledger();
    final eventsBefore = (await db.rows('SELECT COUNT(*) n FROM events')).single['n'];
    await expectLater(
      db.payInstallment(1, 1, 999, DateTime(2026, 2, 5)),
      throwsA(anything),
    );
    final installment = (await db.query(
      'SELECT * FROM installments WHERE number=1',
    )).single;
    expect(installment['paid'], isNull);
    expect(installment['interest_event'], isNull);
    expect(
      (await db.rows('SELECT COUNT(*) n FROM events')).single['n'],
      eventsBefore,
    );
  });
}
