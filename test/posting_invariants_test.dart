import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';

/// FIN-04: every posting path keeps one signed-entry invariant per event, so a
/// future change to an amount or a sign fails a test instead of a report.
void main() {
  test('every posting path keeps its signed entry invariant', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 100000, preferred: true);
    await db.account('Cash', 50000, kind: 'Cash');
    await db.account(
      'Card',
      0,
      kind: 'Credit',
      creditLimit: 1000000,
      included: false,
    );

    Future<int> latest() async =>
        (await db.rows('SELECT MAX(id) id FROM events')).single['id'] as int;

    Future<void> expectEvent(int id, int sum, {int? entries}) async {
      final rows = await db.query(
        'SELECT delta,account FROM entries WHERE event=?', [id],
      );
      expect(rows, isNotEmpty, reason: 'event $id has entries');
      if (entries != null) expect(rows, hasLength(entries));
      expect(
        rows.fold<int>(0, (n, r) => n + (r['delta'] as int)),
        sum,
        reason: 'signed entries of event $id',
      );
      final amount = (await db.query(
        'SELECT amount FROM events WHERE id=?', [id],
      )).single['amount'] as int;
      expect(amount, greaterThan(0), reason: 'event $id amount is positive');
    }

    // Opening balance created with the account.
    final opening = (await db.rows(
      "SELECT id FROM events WHERE kind='opening' ORDER BY id DESC",
    )).first['id'] as int;
    await expectEvent(opening, 50000);

    await db.post('income', 10000, 1, category: 14);
    await expectEvent(await latest(), 10000);

    await db.post('expense', 5000, 1, category: 1);
    await expectEvent(await latest(), -5000);

    await db.post('transfer', 2000, 1, destination: 2);
    await expectEvent(await latest(), 0, entries: 2);

    // A card expense is still one negative entry on the card.
    await db.post('expense', 1000, 3, category: 1);
    await expectEvent(await latest(), -1000);

    // Balance correction: up and down. The expected delta is the requested
    // target minus the actual balance, so it cannot drift with earlier rows.
    Future<int> bankBalance() async =>
        (await db.rows(
              'SELECT COALESCE(SUM(delta),0) v FROM entries WHERE account=1',
            )).single['v']
            as int;
    final before = await bankBalance();
    await db.updateAccount(
      1,
      'Bank',
      archived: false,
      included: true,
      preferred: true,
      correctedBalance: 120000,
    );
    await expectEvent(await latest(), 120000 - before);
    final after = await bankBalance();
    await db.updateAccount(
      1,
      'Bank',
      archived: false,
      included: true,
      preferred: true,
      correctedBalance: 100000,
    );
    await expectEvent(await latest(), 100000 - after);

    // Loan proceeds, then one EMI split into principal and interest events.
    await db.createLoan(
      'Audit loan',
      'Audit lender',
      1,
      200000,
      12,
      6,
      DateTime.now(),
      5,
      false,
      '',
    );
    await expectEvent(await latest(), 200000);
    final loan = (await db.rows('SELECT * FROM loans')).single['id'] as int;
    await db.payInstallment(loan, 1, 1, DateTime.now());
    for (final event in await db.rows(
      "SELECT id FROM events WHERE kind IN ('emi','expense') AND note='Audit loan'",
    )) {
      final id = event['id'] as int;
      final amount = (await db.query(
        'SELECT amount FROM events WHERE id=?', [id],
      )).single['amount'] as int;
      await expectEvent(id, -amount);
    }

    // IOUs: lent money leaves, then comes back; borrowed money arrives, then
    // leaves.
    await db.createIou('Audit person', 30000, 1, true, DateTime.now());
    final lent = (await db.rows(
      "SELECT id FROM events WHERE kind='lend' ORDER BY id DESC",
    )).first['id'] as int;
    await expectEvent(lent, -30000);
    await db.repayIou(lent, 10000, 1, DateTime.now());
    await expectEvent(await latest(), 10000);

    await db.createIou('Audit person', 40000, 1, false, DateTime.now());
    final borrowed = (await db.rows(
      "SELECT id FROM events WHERE kind='borrow' ORDER BY id DESC",
    )).first['id'] as int;
    await expectEvent(borrowed, 40000);
    await db.repayIou(borrowed, 15000, 1, DateTime.now());
    await expectEvent(await latest(), -15000);

    // Global invariants.
    expect(
      (await db.rows(
        'SELECT COUNT(*) n FROM events e WHERE NOT EXISTS(SELECT 1 FROM entries l WHERE l.event=e.id)',
      )).single['n'],
      0,
    );
    expect(
      (await db.rows(
        'SELECT COUNT(*) n FROM entries l WHERE NOT EXISTS(SELECT 1 FROM events e WHERE e.id=l.event) OR NOT EXISTS(SELECT 1 FROM accounts a WHERE a.id=l.account)',
      )).single['n'],
      0,
    );
    expect(await db.rows('PRAGMA foreign_key_check'), isEmpty);

    // The headline balance equals the sum of the eligible account balances.
    final balances = await db.accountBalances(DateTime.now());
    final sum = balances
        .where(
          (a) =>
              a['archived'] == 0 &&
              a['included'] == 1 &&
              a['bank_id'] == null &&
              a['kind'] != 'Credit',
        )
        .fold<int>(0, (n, a) => n + (a['balance'] as int));
    expect(await db.eligibleBalance(DateTime.now()), sum);
  });
}
