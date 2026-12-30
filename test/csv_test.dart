import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/csv_io.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/finance_insights.dart';

Future<Ledger> ledger() async {
  final db = Ledger(NativeDatabase.memory());
  await db.account('Bank', 100000);
  await db.account('Cash', 0);
  return db;
}

Future<int> balance(Ledger db, int account) async =>
    (await db.query(
          'SELECT COALESCE(SUM(delta),0) n FROM entries WHERE account=?',
          [account],
        )).single['n']
        as int;

const importCsvText =
    'Date,Time,Type,Amount,Account,Destination,Category,Labels,Note\r\n'
    '2026-11-01,09:30,Expense,250.50,Bank,,Food & Dining,,Lunch\r\n'
    '2026-11-02,10:00,Income,1000,Bank,,Salary,,Pay\r\n'
    '2026-11-03,11:00,Transfer,100,Bank,Cash,,,Move\r\n'
    '2026-11-04,12:00,Expense,0,Bank,,Food & Dining,,Bad amount\r\n'
    '2026-13-40,12:00,Expense,10,Bank,,Food & Dining,,Bad date\r\n'
    '2026-11-05,12:00,Expense,10,Nope,,Food & Dining,,Bad account\r\n'
    '2026-11-06,12:00,Expense,10,Bank,,Nope,,Bad category\r\n';

void main() {
  test('export is Excel-compatible, filtered and formula-safe', () async {
    final db = await ledger();
    addTearDown(db.close);
    await db.post(
      'expense',
      5000,
      1,
      category: 1,
      note: '=SUM(A1:A2)',
      date: DateTime(2026, 11, 1, 9, 5),
    );
    await db.post(
      'expense',
      700,
      1,
      category: 2,
      note: 'Outside range',
      date: DateTime(2026, 12, 1),
    );
    final csv = await exportCsv(
      db,
      start: DateTime(2026, 11),
      end: DateTime(2026, 12),
      account: 1,
    );
    expect(csv.startsWith('\ufeff'), isTrue);
    expect(csv.contains('\r\n'), isTrue);
    expect(
      csv.contains(
        'Date,Time,Type,Amount,Account,Destination,Category,Labels,Note',
      ),
      isTrue,
    );
    expect(
      csv.contains('2026-11-01,09:05,Expense,50.00,Bank,,Food & Dining,,'),
      isTrue,
    );
    expect(csv.contains("'=SUM(A1:A2)"), isTrue);
    expect(csv, isNot(contains('Outside range')));

    final table = parseCsv(csv);
    expect(table.headers.first, 'Date');
    expect(table.rows, hasLength(1));
    expect(table.rows.first[8], "'=SUM(A1:A2)");
  });

  test('import validates rows, maps columns and skips duplicates', () async {
    final db = await ledger();
    addTearDown(db.close);
    final table = parseCsv(importCsvText);
    final map = CsvColumnMap.detect(table.headers);
    expect(map.complete, isTrue);

    final plan = await planCsv(db, table, map);
    expect(plan.total, 7);
    expect(plan.valid, hasLength(3));
    expect(plan.duplicates, 0);
    expect(plan.invalid.map((e) => e.code).toList(), [
      'amount',
      'date',
      'account',
      'category',
    ]);

    await applyCsv(db, plan.valid);
    expect(await balance(db, 1), 100000 - 25050 + 100000 - 10000);
    expect(await balance(db, 2), 10000);
    expect((await db.rows('SELECT COUNT(*) n FROM events')).single['n'], 4);

    final again = await planCsv(db, table, map);
    expect(again.valid, isEmpty);
    expect(again.duplicates, 3);
    expect(again.invalid, hasLength(4));
  });

  test(
    'import rejects a transfer between linked instruments of one ledger',
    () async {
      final db = await ledger();
      addTearDown(db.close);
      await db.account('UPI', 0, kind: 'UPI', bankId: 1);
      final csv =
          'Date,Type,Amount,Account,Destination,Category,Note\r\n'
          '2026-11-03,Transfer,100,Bank,UPI,,Move\r\n';
      final table = parseCsv(csv);
      final plan = await planCsv(db, table, CsvColumnMap.detect(table.headers));
      expect(plan.valid, isEmpty);
      expect(plan.invalid.single.code, 'sameLedger');
    },
  );

  test(
    'import preserves same-day transactions with different times or categories',
    () async {
      final db = await ledger();
      addTearDown(db.close);
      const csv =
          'Date,Time,Type,Amount,Account,Category,Note\r\n'
          '2026-11-01,09:30,Expense,50,Bank,Food & Dining,Lunch\r\n'
          '2026-11-01,10:30,Expense,50,Bank,Food & Dining,Lunch\r\n'
          '2026-11-01,09:30,Expense,50,Bank,Transport,Lunch\r\n';
      final table = parseCsv(csv);
      final mapping = CsvColumnMap.detect(table.headers);
      final plan = await planCsv(db, table, mapping);
      expect(plan.valid, hasLength(3));
      expect(plan.duplicates, 0);
      await applyCsv(db, plan.valid);
      expect(await balance(db, 1), 85000);
      final repeat = await planCsv(db, table, mapping);
      expect(repeat.valid, isEmpty);
      expect(repeat.duplicates, 3);
    },
  );

  test('identical CSV rows are counted individually and re-import is matched by count', () async {
    final db = await ledger();
    addTearDown(db.close);
    const csv =
        'Date,Time,Type,Amount,Account,Category,Note\r\n'
        '2026-11-01,09:30,Expense,50,Bank,Food & Dining,Lunch\r\n'
        '2026-11-01,09:30,Expense,50,Bank,Food & Dining,Lunch\r\n';
    final table = parseCsv(csv);
    final mapping = CsvColumnMap.detect(table.headers);
    final first = await planCsv(db, table, mapping);
    expect(first.valid, hasLength(2));
    expect(first.duplicates, 0);
    await applyCsv(db, first.valid);
    expect(await balance(db, 1), 90000);
    final repeat = await planCsv(db, table, mapping);
    expect(repeat.valid, isEmpty);
    expect(repeat.duplicates, 2);
  });

  test('search-scoped CSV export keeps every active filter', () async {
    final db = await ledger();
    addTearDown(db.close);
    await db.customStatement(
      "INSERT INTO labels(id,name,color) VALUES(1,'Lunch',0),(2,'Office',1)",
    );
    final day = DateTime(2026, 11, 5, 10);
    await db.post(
      'expense',
      45050,
      1,
      category: 1,
      labels: {1, 2},
      note: 'Keep me',
      date: day,
    );
    await db.post(
      'expense',
      12000,
      1,
      category: 2,
      note: 'Other cat',
      date: day,
    );
    await db.post('income', 500000, 1, category: 14, note: 'Salary', date: day);
    await db.post(
      'transfer',
      10000,
      1,
      destination: 2,
      note: 'Move',
      date: day,
    );
    final start = DateTime(2026, 11), end = DateTime(2026, 12);

    Future<List<List<String>>> rows(HistoryScope scope) async =>
        parseCsv(await exportHistoryScope(db, scope)).rows;

    final byCategory = await rows(
      HistoryScope(category: 1, start: start, end: end),
    );
    expect(byCategory, hasLength(1));
    expect(byCategory.single[2], 'Expense');
    expect(byCategory.single[3], '450.50');
    expect(byCategory.single[8], 'Keep me');
    expect(byCategory.single[7].split('|').toSet(), {'Lunch', 'Office'});

    final byLabel = await rows(HistoryScope(label: 2, start: start, end: end));
    expect(byLabel, hasLength(1));
    expect(byLabel.single[8], 'Keep me');

    final byQuery = await rows(
      HistoryScope(query: 'Salary', start: start, end: end),
    );
    expect(byQuery, hasLength(1));
    expect(byQuery.single[2], 'Income');

    final byKind = await rows(
      HistoryScope(kind: 'transfer', start: start, end: end),
    );
    expect(byKind, hasLength(1));
    expect(byKind.single[2], 'Transfer');

    final byAmount = await rows(
      HistoryScope(minimum: 45050, maximum: 45050, start: start, end: end),
    );
    expect(byAmount, hasLength(1));
    expect(byAmount.single[3], '450.50');

    // A narrowed range still excludes the November rows.
    final december = await rows(
      HistoryScope(category: 1, start: DateTime(2026, 12), end: DateTime(2027)),
    );
    expect(december, isEmpty);
  });

  test('parser handles quoted commas, escaped quotes and a BOM', () {
    final table = parseCsv(
      '\ufeffDate,Note\r\n'
      '2026-11-01,"Lunch, tea"\r\n'
      '2026-11-02,"He said ""hi"""\r\n',
    );
    expect(table.headers, ['Date', 'Note']);
    expect(table.rows[0][1], 'Lunch, tea');
    expect(table.rows[1][1], 'He said "hi"');
  });
}
