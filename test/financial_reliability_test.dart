// Extended financial reliability fixture (Phase 9B).
//
// Expected totals are hand-computed integer paise literals wherever the value
// is knowable from plain arithmetic. Where the exact value depends on the EMI
// rounding plan, the test asserts invariants (the interest charge, one event
// per installment, ledger balance == sum of entries) instead of copying a
// production number back into an expectation.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/csv_io.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/finance_insights.dart';

// --- Hand-computed literals (paise) -----------------------------------------
const mainOpening = 1000000; // ₹10,000.00
const oldOpening = 50000; // ₹500.00
const cardFood = 30000; // ₹300.00
const cardTravel = 5000; // ₹50.00
const cardRepayment = 20000; // ₹200.00
const cashRefund = 7000; // ₹70.00
const oldExpense = 10000; // ₹100.00
const backdatedExpense = 1234; // ₹12.34
const labelledExpense = 2000; // ₹20.00
const overdraftExpense = 15000; // ₹150.00
const janExpense = 999; // ₹9.99
const loanPrincipal = 240000; // ₹2,400.00
const loanRateBasisPoints = 1200; // 12.00% per year
const firstMonthInterest = 2400; // 2,400,000 * 1,200 / 120,000 = 2,400
const lentAmount = 50000; // ₹500.00
const lentRepayment = 20000; // ₹200.00

// income 7,000; expenses: 30,000 + 5,000 + 10,000 + 1,234 + 2,000 + 15,000
// + 2,400 interest.
const expectedIncome = cashRefund;
const expectedExpense = 65634;
const expectedNet = expectedIncome - expectedExpense; // -58,634

final decStart = DateTime(2026, 12, 1);
final janStart = DateTime(2027, 1, 1);
final febStart = DateTime(2027, 2, 1);

class Fixture {
  Fixture(this.db);
  final Ledger db;
  late int main,
      side,
      card,
      old,
      loanBank,
      loan,
      iou,
      iouPayment,
      refundEvent;
}

Future<int> idOf(Ledger db, String sql, List<Object?> args) async =>
    (await db.query(sql, args)).single.values.first as int;

Future<Fixture> build() async {
  final db = Ledger(NativeDatabase.memory());
  await db.account('Main', mainOpening);
  await db.account('Side', 0);
  await db.account('Card', 0, kind: 'Credit', creditLimit: 500000);
  await db.account('Old', oldOpening);
  await db.account('Loan Bank', 0);
  final f = Fixture(db);
  f.main = await idOf(db, "SELECT id FROM accounts WHERE name='Main'", []);
  f.side = await idOf(db, "SELECT id FROM accounts WHERE name='Side'", []);
  f.card = await idOf(db, "SELECT id FROM accounts WHERE name='Card'", []);
  f.old = await idOf(db, "SELECT id FROM accounts WHERE name='Old'", []);
  f.loanBank = await idOf(
    db,
    "SELECT id FROM accounts WHERE name='Loan Bank'",
    [],
  );
  await db.customStatement(
    "INSERT INTO labels(id,name,color) VALUES(1,'Shared meal',0),(2,'Office',1),(3,'Family',2)",
  );

  // Credit card purchases and a repayment (a transfer, not a second expense).
  await db.post(
    'expense',
    cardFood,
    f.card,
    category: 1,
    date: DateTime(2026, 12, 2, 10),
  );
  await db.post(
    'expense',
    cardTravel,
    f.card,
    category: 2,
    date: DateTime(2026, 12, 3, 11),
  );
  await db.post(
    'transfer',
    cardRepayment,
    f.main,
    destination: f.card,
    date: DateTime(2026, 12, 4, 12),
  );

  // A cash refund is recorded as income: the ledger has no refund kind.
  f.refundEvent = await db.post(
    'income',
    cashRefund,
    f.main,
    category: 15,
    date: DateTime(2026, 12, 5, 13),
  );

  // Loan: the disbursement is cash, not income; only interest is an expense.
  await db.createLoan(
    'Car loan',
    'HDFC',
    f.loanBank,
    loanPrincipal,
    loanRateBasisPoints,
    12,
    DateTime(2026, 12, 6),
    5,
    false,
    '',
  );
  f.loan = await idOf(db, 'SELECT id FROM loans LIMIT 1', []);
  await db.payInstallment(
    f.loan,
    1,
    f.loanBank,
    DateTime(2026, 12, 20),
  );

  // Lending and its repayment: both move cash, neither is income/expense.
  await db.createIou(
    'Ravi',
    lentAmount,
    f.main,
    true,
    DateTime(2026, 12, 8),
  );
  f.iou = await idOf(db, 'SELECT id FROM ious LIMIT 1', []);
  await db.repayIou(f.iou, lentRepayment, f.main, DateTime(2026, 12, 12));
  f.iouPayment = await idOf(db, 'SELECT event FROM iou_payments LIMIT 1', []);

  // Archived account with history, a backdated post, labels and an overdraft.
  await db.post(
    'expense',
    oldExpense,
    f.old,
    category: 3,
    date: DateTime(2026, 12, 9),
  );
  await db.updateAccount(
    f.old,
    'Old',
    archived: true,
    included: false,
    preferred: false,
  );
  await db.post(
    'expense',
    backdatedExpense,
    f.main,
    category: 1,
    date: DateTime(2026, 12, 1, 0, 0),
  );
  await db.post(
    'expense',
    labelledExpense,
    f.main,
    category: 3,
    labels: {1, 2, 3},
    date: DateTime(2026, 12, 10),
  );
  await db.post(
    'expense',
    overdraftExpense,
    f.side,
    category: 3,
    date: DateTime(2026, 12, 11),
  );
  // Cross-year: belongs to January, never December.
  await db.post(
    'expense',
    janExpense,
    f.main,
    category: 1,
    date: DateTime(2027, 1, 1),
  );
  return f;
}

Future<int> balanceOf(Ledger db, int account, [DateTime? day]) async {
  final rows = await db.accountBalances(day ?? DateTime(2026, 12, 31));
  return rows.firstWhere((r) => r['id'] == account)['balance'] as int;
}

int total(List<Map<String, dynamic>> rows, String key) =>
    rows.fold<int>(0, (sum, row) => sum + (row[key] as int));

void main() {
  test('December report counts every cash event exactly once', () async {
    final f = await build();
    addTearDown(f.db.close);
    final db = f.db;

    final month = (await db.report('month', decStart, janStart)).single;
    expect(month['income'], expectedIncome);
    expect(month['expense'], expectedExpense);
    expect((month['income'] as int) - (month['expense'] as int), expectedNet);

    // Day buckets and category rows add up to the same month totals.
    final days = await db.report('day', decStart, janStart);
    expect(total(days, 'income'), expectedIncome);
    expect(total(days, 'expense'), expectedExpense);
    final categories = await db.report('category', decStart, janStart);
    expect(total(categories, 'income'), expectedIncome);
    expect(total(categories, 'expense'), expectedExpense);
    final byName = {for (final r in categories) r['bucket']: r};
    expect(byName['Food & Dining']!['expense'], cardFood + backdatedExpense);
    expect(byName['Transport']!['expense'], cardTravel);
    expect(byName['Loan Interest']!['expense'], firstMonthInterest);

    // The transfer, loan, EMI principal, lending and repayment exist but are
    // deliberately outside the income/expense report.
    for (final kind in ['transfer', 'loan', 'emi', 'lend', 'received']) {
      expect(
        (await db.query('SELECT COUNT(*) n FROM events WHERE kind=?', [
          kind,
        ])).single['n'],
        greaterThan(0),
        reason: kind,
      );
    }
    final interestEvents = await db.query(
      "SELECT COUNT(*) n,COALESCE(SUM(amount),0) total FROM events WHERE kind='expense' AND category=(SELECT id FROM categories WHERE name='Loan Interest')",
    );
    expect(interestEvents.single['n'], 1);
    expect(interestEvents.single['total'], firstMonthInterest);
  });

  test('credit card: purchases are expenses once, repayment is not', () async {
    final f = await build();
    addTearDown(f.db.close);
    final db = f.db;

    // Two purchases (35,000) minus a 20,000 repayment: 15,000 owed.
    expect(await balanceOf(db, f.card), -(cardFood + cardTravel - cardRepayment));
    final cardReport = (await db.report(
      'account',
      decStart,
      janStart,
      account: f.card,
    )).single;
    expect(cardReport['income'], 0);
    expect(cardReport['expense'], cardFood + cardTravel);
    // The repayment moved both balances but added no expense.
    expect(
      await balanceOf(db, f.main),
      1000000 + cashRefund - cardRepayment - lentAmount + lentRepayment -
          backdatedExpense - labelledExpense,
    );
  });

  test('loan: disbursement is not income and principal is not expense', () async {
    final f = await build();
    addTearDown(f.db.close);
    final db = f.db;

    final installment =
        (await db.query(
              'SELECT principal,interest FROM installments WHERE loan=? AND number=1',
              [f.loan],
            )).single;
    final principal = installment['principal'] as int;
    final interest = installment['interest'] as int;
    expect(interest, firstMonthInterest);
    expect(principal, greaterThan(0));

    // Exactly one installment was recorded, split into one principal and one
    // interest event.
    expect(
      (await db.query(
        "SELECT COUNT(*) n FROM events WHERE kind='emi'",
      )).single['n'],
      1,
    );
    expect(
      (await db.query(
        "SELECT COUNT(*) n FROM events WHERE kind='expense' AND category=(SELECT id FROM categories WHERE name='Loan Interest')",
      )).single['n'],
      1,
    );
    expect(
      (await db.query(
        "SELECT SUM(amount) s FROM events WHERE kind='emi'",
      )).single['s'],
      principal,
    );
    // Cash left the loan account exactly for principal + interest.
    expect(
      await balanceOf(db, f.loanBank),
      loanPrincipal - principal - interest,
    );
    // Entries and account balance agree for every account.
    for (final id in [f.main, f.side, f.card, f.old, f.loanBank]) {
      final entries = (await db.query(
        'SELECT COALESCE(SUM(l.delta),0) s FROM entries l JOIN events e ON e.id=l.event WHERE l.account=? AND e.stamp<?',
        [id, Ledger.endOfDay(DateTime(2026, 12, 31))],
      )).single['s'];
      expect(await balanceOf(db, id), entries, reason: 'account $id');
    }
    // The full installment was not charged to the expense report.
    expect(
      (await db.report('month', decStart, janStart)).single['expense'],
      expectedExpense,
    );
  });

  test('lending: cash moves, report does not, reversal restores', () async {
    final f = await build();
    addTearDown(f.db.close);
    final db = f.db;

    final before = (await db.report('month', decStart, janStart)).single;
    final remaining =
        (await db.query('SELECT remaining FROM iou_balances WHERE id=?', [
              f.iou,
            ])).single['remaining'];
    expect(remaining, lentAmount - lentRepayment);

    final mainBefore = await balanceOf(db, f.main);
    await db.removeIouPayment(f.iouPayment);
    expect(await balanceOf(db, f.main), mainBefore - lentRepayment);
    expect(
      (await db.query('SELECT remaining FROM iou_balances WHERE id=?', [
        f.iou,
      ])).single['remaining'],
      lentAmount,
    );
    final after = (await db.report('month', decStart, janStart)).single;
    expect(after['income'], before['income']);
    expect(after['expense'], before['expense']);
  });

  test('archived account keeps its history but rejects new posts', () async {
    final f = await build();
    addTearDown(f.db.close);
    final db = f.db;

    expect(
      (await db.query('SELECT archived FROM accounts WHERE id=?', [
        f.old,
      ])).single['archived'],
      1,
    );
    expect(await balanceOf(db, f.old), oldOpening - oldExpense);
    final oldReport = (await db.report(
      'account',
      decStart,
      janStart,
      account: f.old,
    )).single;
    expect(oldReport['expense'], oldExpense);
    // Archived history is still exported.
    final csv = await exportCsv(db, start: decStart, end: janStart, account: f.old);
    expect(parseCsv(csv).rows, hasLength(1));
    await expectLater(
      db.post('expense', 100, f.old, category: 1, date: DateTime(2026, 12, 20)),
      throwsA(isA<FormatException>()),
    );
  });

  test('negative balance is reported, not clamped', () async {
    final f = await build();
    addTearDown(f.db.close);
    final db = f.db;

    expect(await balanceOf(db, f.side), -overdraftExpense);
    final sideReport = (await db.report(
      'account',
      decStart,
      janStart,
      account: f.side,
    )).single;
    expect(sideReport['expense'], overdraftExpense);
    // The account list keeps the negative value and does not hide the account.
    final rows = await db.accountBalances(DateTime(2026, 12, 31));
    expect(rows.where((r) => r['id'] == f.side), hasLength(1));
  });

  test('Reports, Search, details and CSV agree for one scope', () async {
    final f = await build();
    addTearDown(f.db.close);
    final db = f.db;
    final scope = HistoryScope(start: decStart, end: janStart);

    final report = (await db.report('month', decStart, janStart)).single;
    final search = await db.searchHistory(scope);
    expect(search.income, report['income']);
    expect(search.expense, report['expense']);
    expect(search.net, expectedNet);
    // 13 non-opening December events: 2 card purchases, transfer, refund,
    // loan, EMI principal, interest, lend, received, old, backdated, labels,
    // overdraft.
    expect(search.count, 13);
    expect(search.rows, hasLength(13));
    // Jan 1 is outside the half-open December range.
    expect(
      search.rows.where((r) => (r['stamp'] as int) >= janStart.millisecondsSinceEpoch),
      isEmpty,
    );

    // Every row is reachable by id (transaction details).
    for (final row in search.rows) {
      final detail = await db.eventById(row['id'] as int);
      expect(detail, isNotNull);
      expect(detail!['amount'], row['amount']);
    }

    // Scoped CSV carries the same rows and the same money columns.
    final scoped = parseCsv(await exportHistoryScope(db, scope));
    expect(scoped.rows, hasLength(13));
    final typeIndex = scoped.headers.indexOf('Type');
    final amountIndex = scoped.headers.indexOf('Amount');
    var csvIncome = 0, csvExpense = 0;
    for (final row in scoped.rows) {
      final amount = (double.parse(row[amountIndex].replaceAll(',', '')) * 100)
          .round();
      if (row[typeIndex] == 'Income') csvIncome += amount;
      if (row[typeIndex] == 'Expense') csvExpense += amount;
    }
    expect(csvIncome, expectedIncome);
    expect(csvExpense, expectedExpense);

    // The plain range export uses the same event set.
    final plain = parseCsv(await exportCsv(db, start: decStart, end: janStart));
    expect(plain.rows, hasLength(13));

    // Multiple labels on one event: one row per label scope, never doubled.
    for (final label in [1, 2, 3]) {
      final byLabel = await db.searchHistory(HistoryScope(label: label));
      expect(byLabel.count, 1);
      expect(byLabel.expense, labelledExpense);
    }

    // Empty period: nothing is invented.
    final empty = await db.searchHistory(
      HistoryScope(start: febStart, end: DateTime(2027, 3)),
    );
    expect(empty.count, 0);
    expect(empty.rows, isEmpty);
    expect(empty.income, 0);
    expect(empty.expense, 0);
    expect(await db.report('month', febStart, DateTime(2027, 3)), isEmpty);
  });

  test('reversing a refund removes exactly its amount', () async {
    final f = await build();
    addTearDown(f.db.close);
    final db = f.db;
    final before = await balanceOf(db, f.main);
    await db.remove(f.refundEvent);
    expect(await balanceOf(db, f.main), before - cashRefund);
    final month = (await db.report('month', decStart, janStart)).single;
    expect(month['income'], 0);
    expect(month['expense'], expectedExpense);
    expect(
      (await db.query(
        "SELECT COUNT(*) n FROM events WHERE kind='income'",
      )).single['n'],
      0,
    );
  });
}
