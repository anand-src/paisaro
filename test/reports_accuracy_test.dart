// Independent Reports accuracy fixture.
//
// Every expected number below is a hand-computed literal in integer paise.
// The production report query, formatter and aggregation helpers are only used
// to obtain the *observed* values, never to derive the expectation.
//
// The host machine runs in India Standard Time (UTC+05:30), so Dart local time
// and SQLite 'localtime' are the Asia/Kolkata calendar used by the app.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/finance_insights.dart';

// --- Fixed literals (paise) -------------------------------------------------
const openingA = 1000000; // ₹10,000.00
const openingB = 200000; // ₹2,000.00
const salary = 1250000; // ₹12,500.00
const food = 45050; // ₹450.50
const travel = 12000; // ₹120.00
const transfer = 200000; // ₹2,000.00
const otherIncome = 2500; // ₹25.00
const janExpense = 1234; // ₹12.34

const expectedIncome = 1252500; // salary + other income
const expectedExpense = 57050; // food + travel
const expectedNet = 1195450; // income - expense
const expectedClosingA = 2004950; // 1,000,000 + 1,250,000 - 45,050 - 200,000
const expectedClosingB = 390500; // 200,000 - 12,000 + 200,000 + 2,500
const expectedCombined = 2395450; // closing A + closing B

const dec2to4Expense = 57050; // food + travel, transfer excluded
final decStart = DateTime(2026, 12, 1);
final janStart = DateTime(2027, 1, 1);
final febStart = DateTime(2027, 2, 1);

int total(List<Map<String, dynamic>> rows, String key) =>
    rows.fold<int>(0, (sum, row) => sum + (row[key] as int));

Map<String, dynamic> onlyRow(List<Map<String, dynamic>> rows) {
  expect(rows, hasLength(1));
  return rows.single;
}

/// Real ledger methods only: account(), post(), remove().
Future<Ledger> buildFixture({Ledger? ledger}) async {
  final db = ledger ?? Ledger(NativeDatabase.memory());
  await db.account('A', 0);
  await db.account('B', 0);
  // Prior opening balances, dated before December.
  await db.post('opening', openingA, 1, date: DateTime(2026, 11, 30, 12));
  await db.post('opening', openingB, 2, date: DateTime(2026, 11, 30, 12));
  await db.customStatement(
    "INSERT INTO labels(id,name,color) VALUES(1,'Shared meal',0),(2,'Office',1)",
  );
  await db.post('income', salary, 1, category: 14, date: DateTime(2026, 12, 1));
  await db.post(
    'expense',
    food,
    1,
    category: 1,
    note: 'Lunch with team\nSecond line note',
    labels: {1, 2},
    date: DateTime(2026, 12, 2, 9, 41),
  );
  await db.post(
    'expense',
    travel,
    2,
    category: 2,
    date: DateTime(2026, 12, 3, 8, 10),
  );
  await db.post(
    'transfer',
    transfer,
    1,
    destination: 2,
    date: DateTime(2026, 12, 4, 15),
  );
  await db.post(
    'income',
    otherIncome,
    2,
    category: 15,
    date: DateTime(2026, 12, 31, 23, 59, 59),
  );
  await db.post(
    'expense',
    janExpense,
    2,
    category: 1,
    date: DateTime(2027, 1, 1),
  );
  return db;
}

Future<int> balanceOf(Ledger db, int account) async {
  final rows = await db.accountBalances(DateTime(2026, 12, 31));
  return rows.firstWhere((r) => r['id'] == account)['balance'] as int;
}

void main() {
  test(
    'December 2026 INR fixture matches hand-computed report totals',
    () async {
      final db = await buildFixture();
      addTearDown(db.close);

      final month = await db.report('month', decStart, janStart);
      final row = onlyRow(month);
      expect(row['bucket'], '2026-12');
      expect(row['income'], expectedIncome);
      expect(row['expense'], expectedExpense);
      expect((row['income'] as int) - (row['expense'] as int), expectedNet);

      final days = await db.report('day', decStart, janStart);
      expect(total(days, 'income'), expectedIncome);
      expect(total(days, 'expense'), expectedExpense);

      // Five December events, one of which is an internal transfer.
      final eventCount =
          (await db.query(
                'SELECT COUNT(*) n FROM events WHERE stamp>=? AND stamp<?',
                [
                  decStart.millisecondsSinceEpoch,
                  janStart.millisecondsSinceEpoch,
                ],
              )).single['n']
              as int;
      expect(eventCount, 5);
      // Four income/expense events; opening balances are not income.
      final cashCount =
          (await db.query(
                "SELECT COUNT(*) n FROM events WHERE kind IN ('income','expense') AND stamp>=? AND stamp<?",
                [
                  decStart.millisecondsSinceEpoch,
                  janStart.millisecondsSinceEpoch,
                ],
              )).single['n']
              as int;
      expect(cashCount, 4);

      // Opening balances never inflate income: income is exactly the two posts.
      expect(await balanceOf(db, 1), expectedClosingA);
      expect(await balanceOf(db, 2), expectedClosingB);
      expect(await balanceOf(db, 1) + await balanceOf(db, 2), expectedCombined);
      // Combined closing = opening + net cash flow (transfer cancels).
      expect(openingA + openingB + expectedNet, expectedCombined);
    },
  );

  test(
    'transfer changes balances but contributes zero to report metrics',
    () async {
      final db = await buildFixture();
      addTearDown(db.close);

      final beforeA = openingA + salary - food;
      final transferRow = (await db.report('month', decStart, janStart)).single;
      expect(transferRow['income'], expectedIncome); // no +200000 transfer
      expect(transferRow['expense'], expectedExpense); // no -200000 transfer
      expect(beforeA, 2204950); // hand-computed A before transfer
      expect(await balanceOf(db, 1), beforeA - transfer);
      expect(
        await balanceOf(db, 2),
        openingB + otherIncome + transfer - travel,
      );

      // Account scope shows only that account's cash flow, never the transfer.
      final aOnly = (await db.report(
        'account',
        decStart,
        janStart,
        account: 1,
      )).single;
      expect(aOnly['income'], salary);
      expect(aOnly['expense'], food);
      final bOnly = (await db.report(
        'account',
        decStart,
        janStart,
        account: 2,
      )).single;
      expect(bOnly['income'], otherIncome);
      expect(bOnly['expense'], travel);
      // B's balance moved by +190,500; its cash-flow net is -9,500; the
      // difference is exactly the received internal transfer.
      expect(await balanceOf(db, 2) - openingB, 190500);
      expect((bOnly['income'] as int) - (bOnly['expense'] as int), -9500);
      expect(190500 - (-9500), transfer);
    },
  );

  test('Dec 2-4 window, category split and label de-duplication', () async {
    final db = await buildFixture();
    addTearDown(db.close);

    final window = await db.report(
      'day',
      DateTime(2026, 12, 2),
      DateTime(2026, 12, 5),
    );
    expect(total(window, 'expense'), dec2to4Expense);
    expect(total(window, 'income'), 0);
    expect(total(window, 'income') - total(window, 'expense'), -57050);

    final categories = {
      for (final r in await db.report('category', decStart, janStart))
        r['bucket']: r,
    };
    expect(categories['Food & Dining']!['expense'], food);
    expect(categories['Transport']!['expense'], travel);
    expect(categories['Salary']!['income'], salary);
    // Transfer has no category row and adds nothing.
    final categoryExpense = categories.values.fold<int>(
      0,
      (sum, r) => sum + (r['expense'] as int),
    );
    expect(categoryExpense, expectedExpense);

    // Two labels on one event must not double the expense.
    final labelRows =
        (await db.query('SELECT COUNT(*) n FROM event_labels')).single['n']
            as int;
    expect(labelRows, 2);
    final byLabel1 = await db.searchHistory(
      HistoryScope(label: 1, start: decStart, end: janStart),
    );
    final byLabel2 = await db.searchHistory(
      HistoryScope(label: 2, start: decStart, end: janStart),
    );
    expect(byLabel1.count, 1);
    expect(byLabel2.count, 1);
    expect(byLabel1.expense, food);
    expect(byLabel2.expense, food);
    expect(
      byLabel1.expense + byLabel2.expense,
      food * 2,
    ); // two separate scopes
    expect(byLabel1.expense, isNot(food * 2)); // never doubled inside one scope
  });

  test('empty month and adjacent January boundary', () async {
    final db = await buildFixture();
    addTearDown(db.close);

    expect(await db.report('month', febStart, DateTime(2027, 3)), isEmpty);

    final january = (await db.report(
      'month',
      janStart,
      DateTime(2027, 2),
    )).single;
    expect(january['income'], 0);
    expect(january['expense'], janExpense);

    // Midnight boundaries: Dec 1 00:00 included, Jan 1 00:00 excluded.
    final upToMidnight = await db.report('day', decStart, DateTime(2027, 1, 1));
    expect(total(upToMidnight, 'income'), expectedIncome);
    expect(total(upToMidnight, 'expense'), expectedExpense);
    final fromMidnight = await db.report(
      'day',
      DateTime(2027, 1, 1),
      DateTime(2027, 1, 2),
    );
    expect(total(fromMidnight, 'income'), 0);
    expect(total(fromMidnight, 'expense'), janExpense);
  });

  test(
    'leap day and cross-year ranges use local calendar boundaries',
    () async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('A', 0);
      await db.post(
        'expense',
        111,
        1,
        category: 1,
        date: DateTime(2028, 2, 29, 0, 0),
      );
      await db.post(
        'expense',
        222,
        1,
        category: 1,
        date: DateTime(2028, 3, 1, 0, 0),
      );
      await db.post(
        'expense',
        333,
        1,
        category: 1,
        date: DateTime(2027, 12, 31, 23, 59, 59),
      );

      final feb = (await db.report(
        'month',
        DateTime(2028, 2),
        DateTime(2028, 3),
      )).single;
      expect(feb['expense'], 111);
      final crossYear = await db.report(
        'month',
        DateTime(2027, 12),
        DateTime(2028, 1),
      );
      expect(total(crossYear, 'expense'), 333);
      final both = await db.report(
        'day',
        DateTime(2027, 12, 31),
        DateTime(2028, 3, 2),
      );
      expect(total(both, 'expense'), 333 + 111 + 222);
    },
  );

  test('edit and delete update reports and durable balances', () async {
    final db = await buildFixture();
    addTearDown(db.close);

    final foodId =
        (await db.query(
              "SELECT id FROM events WHERE kind='expense' AND amount=?",
              [food],
            )).single['id']
            as int;
    final travelId =
        (await db.query(
              "SELECT id FROM events WHERE kind='expense' AND amount=?",
              [travel],
            )).single['id']
            as int;

    // Food ₹450.50 -> ₹500.50.
    await db.post(
      'expense',
      50050,
      1,
      category: 1,
      note: 'Lunch with team\nSecond line note',
      labels: {1, 2},
      date: DateTime(2026, 12, 2, 9, 41),
      edit: foodId,
    );
    var month = (await db.report('month', decStart, janStart)).single;
    expect(month['expense'], 62050); // 50,050 + 12,000
    expect((month['income'] as int) - (month['expense'] as int), 1190450);

    // Remove Travel.
    await db.remove(travelId);
    month = (await db.report('month', decStart, janStart)).single;
    expect(month['expense'], 50050);
    expect((month['income'] as int) - (month['expense'] as int), 1202450);
    expect(await balanceOf(db, 2), openingB + otherIncome + transfer);
  });

  test('cold reopen keeps exact totals and the two-line note', () async {
    final dir = Directory.systemTemp.createTempSync('paisaro_phase9_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/ledger.sqlite');
    var db = await buildFixture(ledger: Ledger(NativeDatabase(file)));
    await db.close();

    db = Ledger(NativeDatabase(file));
    addTearDown(db.close);
    final month = (await db.report('month', decStart, janStart)).single;
    expect(month['income'], expectedIncome);
    expect(month['expense'], expectedExpense);
    expect(await balanceOf(db, 1), expectedClosingA);
    expect(await balanceOf(db, 2), expectedClosingB);
    final note = (await db.query(
      "SELECT note FROM events WHERE kind='expense' AND amount=?",
      [food],
    )).single['note'];
    expect(note, 'Lunch with team\nSecond line note');
  });

  test(
    'fresh fixture repeats the original scenario after the writes',
    () async {
      for (var run = 0; run < 2; run++) {
        final db = await buildFixture();
        final month = (await db.report('month', decStart, janStart)).single;
        expect(month['income'], expectedIncome);
        expect(month['expense'], expectedExpense);
        expect(await balanceOf(db, 1), expectedClosingA);
        expect(await balanceOf(db, 2), expectedClosingB);
        await db.close();
      }
    },
  );
}
