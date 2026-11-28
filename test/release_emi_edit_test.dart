import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/backup.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/emi.dart';
import 'package:paisaro/core/health.dart';

void main() {
  late Ledger db;
  setUp(() async {
    db = Ledger(NativeDatabase.memory());
    await db.account('Disposable bank', 1000000);
    await db.createLoan(
      'Fixture loan',
      'Fixture lender',
      1,
      100000,
      0,
      4,
      DateTime(2026, 1, 1),
      31,
      true,
      'Do not change',
    );
  });
  tearDown(() => db.close());
  test(
    'editing future EMI preserves paid history, balances and original terms',
    () async {
      await db.payInstallment(1, 1, 1, DateTime(2026, 2, 1));
      final paid = await db.rows(
        'SELECT * FROM installments WHERE paid IS NOT NULL',
      );
      final events = await db.rows('SELECT * FROM events');
      final entries = await db.rows('SELECT * FROM entries');
      final terms = await db.rows('SELECT * FROM loans');
      await db.updateScheduledEmi(
        1,
        40000,
        expectedNextNumber: 2,
        expectedRemaining: 75000,
        expectedNextAmount: 25000,
      );
      expect(
        await db.rows('SELECT * FROM installments WHERE paid IS NOT NULL'),
        paid,
      );
      expect(await db.rows('SELECT * FROM events'), events);
      expect(await db.rows('SELECT * FROM entries'), entries);
      expect(await db.rows('SELECT * FROM loans'), terms);
      final pending = await db.rows(
        'SELECT * FROM installments WHERE paid IS NULL ORDER BY number',
      );
      expect(pending.map((row) => row['principal']).toList(), [40000, 35000]);
      expect(pending.first['number'], 2);
      expect((await checkHealth(db)).map((issue) => '${issue.code}: ${issue.detail}').toList(), isEmpty);
      await restoreSnapshot(
        db,
        await decodeBackup(await encodeBackup(await snapshot(db))),
      );
      expect(
        await db.rows(
          'SELECT * FROM installments WHERE paid IS NULL ORDER BY number',
        ),
        pending,
      );
      expect((await checkHealth(db)).map((issue) => '${issue.code}: ${issue.detail}').toList(), isEmpty);
    },
  );
  test(
    'interest projection uses remaining principal, never rewrites old interest',
    () async {
      await db.customStatement('DELETE FROM installments');
      await db.customStatement('DELETE FROM loans');
      await db.createLoan(
        'Interest loan',
        'Fixture lender',
        1,
        100000,
        1200,
        12,
        DateTime(2026, 1, 1),
        5,
        true,
        '',
      );
      await db.payInstallment(1, 1, 1, DateTime(2026, 2));
      final unpaid = await db.rows(
        'SELECT * FROM installments WHERE paid IS NULL ORDER BY number',
      );
      final remaining = unpaid.fold<int>(
        0,
        (n, row) => n + (row['principal'] as int),
      );
      final expected = schedule(
        remaining,
        1200,
        unpaid.length,
        customEmi: 15000,
      );
      final paid = await db.rows(
        'SELECT * FROM installments WHERE paid IS NOT NULL',
      );
      await db.updateScheduledEmi(
        1,
        15000,
        expectedNextNumber: 2,
        expectedRemaining: remaining,
        expectedNextAmount:
            (unpaid.first['principal'] as int) +
            (unpaid.first['interest'] as int),
      );
      expect(
        await db.rows('SELECT * FROM installments WHERE paid IS NOT NULL'),
        paid,
      );
      final result = await db.rows(
        'SELECT * FROM installments WHERE paid IS NULL ORDER BY number',
      );
      expect(
        result.map((row) => row['interest']).toList(),
        expected.map((i) => i.interest).toList(),
      );
      expect(
        result.fold<int>(0, (n, row) => n + (row['principal'] as int)),
        remaining,
      );
    },
  );
  test('blank-equivalent, zero, negative or nonamortizing edits cannot change schedule', () async {
    final before = (await snapshot(db))['tables'];
    for (final amount in [0, -1, 1]) {
      await expectLater(
        db.updateScheduledEmi(
          1,
          amount,
          expectedNextNumber: 1,
          expectedRemaining: 100000,
          expectedNextAmount: 25000,
        ),
        throwsFormatException,
      );
      expect((await snapshot(db))['tables'], before);
    }
  });
  test(
    'stale edit after payment fails without changing paid balances',
    () async {
      await db.payInstallment(1, 1, 1, DateTime(2026, 2));
      final before = (await snapshot(db))['tables'];
      await expectLater(
        db.updateScheduledEmi(
          1,
          40000,
          expectedNextNumber: 1,
          expectedRemaining: 100000,
          expectedNextAmount: 25000,
        ),
        throwsFormatException,
      );
      expect((await snapshot(db))['tables'], before);
    },
  );
  test('second stale editor cannot overwrite a changed schedule', () async {
    await db.updateScheduledEmi(
      1,
      40000,
      expectedNextNumber: 1,
      expectedRemaining: 100000,
      expectedNextAmount: 25000,
    );
    final before = (await snapshot(db))['tables'];
    await expectLater(
      db.updateScheduledEmi(
        1,
        50000,
        expectedNextNumber: 1,
        expectedRemaining: 100000,
        expectedNextAmount: 25000,
      ),
      throwsFormatException,
    );
    expect((await snapshot(db))['tables'], before);
  });
}
