import 'package:paisaro_glass/paisaro_glass.dart';
import 'package:paisaro/app/search_discovery.dart';
import 'package:drift/native.dart';

import 'dart:ui' show SemanticsAction;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/flows.dart';
import 'package:paisaro/app/labels.dart';
import 'package:paisaro/app/profile.dart';
import 'package:paisaro/app/transaction_row.dart';
import 'package:paisaro/core/csv_io.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/finance_insights.dart';
import 'package:paisaro/main.dart';

import 'search_update_test.dart' as discovery;

void main() {
  testWidgets('pagination remains functional with Android Remove animations', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 100000);
    await db.account('Cash', 10000, kind: 'Cash');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [ledger.overrideWithValue(db)],
        child: const Paisaro(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accounts').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('account-page-2')));
    await tester.pumpAndSettle();
    final dynamic state = tester.state(find.byType(Book));
    expect(state.selectedAccount['name'], 'Cash');
    expect(tester.widget<PageView>(find.byType(PageView)).controller!.page, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets(
    'View all preserves amount sorting across different transaction dates',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Bank', 100000);
      final now = DateTime.now();
      for (final row in [(9000, 1), (8000, 2), (7000, 1)]) {
        await db.post(
          'expense',
          row.$1,
          1,
          category: 1,
          date: DateTime(now.year, now.month, row.$2),
        );
      }
      await tester.pumpWidget(
        ProviderScope(
          overrides: [ledger.overrideWithValue(db)],
          child: const Paisaro(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Search').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Date: newest first'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Amount: highest first').last); await tester.pumpAndSettle();
        await tester.tap(find.text('Amount: highest first').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Apply order'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('View all')); await tester.pumpAndSettle(); await tester.tap(find.text('View all'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<TransactionRow>(find.byType(TransactionRow))
            .map((row) => row.row['amount']),
        [9000, 8000, 7000],
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'Search sorting, net/count and validated amount filters work through the UI',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        tester.view.physicalSize = const Size(390, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final db = Ledger(NativeDatabase.memory());
        addTearDown(db.close);
        await discovery.seed(db);
        await tester.pumpWidget(discovery.host(discovery.page(db)));
        await tester.pumpAndSettle();
        expect(find.textContaining('Net cash flow'), findsOneWidget);
        expect(find.textContaining('3 matches'), findsOneWidget);
        expect(
          tester
              .getSemantics(find.byType(SearchResultCell).first)
              .getSemanticsData()
              .hasAction(SemanticsAction.tap),
          isTrue,
        );
        await tester.tap(find.text('Date: newest first'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Amount: highest first').last); await tester.pumpAndSettle();
        await tester.tap(find.text('Amount: highest first').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Apply order'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<SearchResultCell>(find.byType(SearchResultCell).first)
              .row['amount'],
          23800,
        );
        await tester.tap(find.byWidgetPredicate((w)=>w is GlassTap && w.label == 'Filters').first);
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const ValueKey('filter-minimum')),
        );
        await tester.enterText(
          find.byKey(const ValueKey('filter-minimum')),
          '300',
        );
        await tester.enterText(
          find.byKey(const ValueKey('filter-maximum')),
          '200',
        );
        await tester.tap(find.text('Apply Filters'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Enter a valid amount range with up to two decimal places.',
          ),
          findsOneWidget,
        );
        await tester.enterText(
          find.byKey(const ValueKey('filter-minimum')),
          '200',
        );
        await tester.enterText(
          find.byKey(const ValueKey('filter-maximum')),
          '240',
        );
        await tester.tap(find.text('Apply Filters'));
        await tester.pumpAndSettle();
        expect(find.textContaining('1 matches'), findsOneWidget);
        expect(find.byType(SearchResultCell), findsOneWidget);
        expect(
          tester
              .widget<SearchResultCell>(find.byType(SearchResultCell))
              .row['amount'],
          23800,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      } finally {
        semantics.dispose();
      }
    },
  );
  test('balance series comes from signed entries, linked instruments share an owner', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 100001);
    await db.account('Debit', 0, kind: 'Debit', bankId: 1);
    await db.account('Cash', 20000, kind: 'Cash');
    await db.post('expense', 12345, 2, category: 1);
    await db.post('income', 50001, 1, category: 14);
    await db.post('transfer', 10000, 1, destination: 3);
    final rows = await db.rows('SELECT * FROM accounts ORDER BY id');
    final bank = await db.accountBalanceHistory(rows[0], DateTime.now());
    final debit = await db.accountBalanceHistory(rows[1], DateTime.now());
    final cash = await db.accountBalanceHistory(rows[2], DateTime.now());
    expect(bank.last.paise, 127657);
    expect(debit.map((p) => p.paise), bank.map((p) => p.paise));
    expect(cash.last.paise, 30000);
    final result = await db.searchHistory(const HistoryScope());
    expect(result.count, 3);
    expect(result.income, 50001);
    expect(result.expense, 12345);
    expect(result.net, 37656); // Not the available account balance.
    expect(await db.rows('SELECT COUNT(*) n FROM events'), [
      {'n': 5},
    ]);
  });

  test('full-match counts, sorting and amount ranges preserve filters and precision', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 100000);
    await db.saveGroup(label: true, name: 'College', color: 1);
    await db.post(
      'expense',
      30001,
      1,
      category: 1,
      note: 'Zebra',
      labels: {1},
      date: DateTime(2026, 1, 1),
    );
    await db.post(
      'income',
      50001,
      1,
      category: 14,
      note: 'Alpha',
      date: DateTime(2026, 1, 3),
    );
    await db.post(
      'expense',
      20001,
      1,
      category: 1,
      note: 'Beta',
      date: DateTime(2026, 1, 2),
    );
    for (final order in HistoryOrder.values) {
      final result = await db.searchHistory(
        const HistoryScope(),
        order: order,
        limit: 1,
      );
      expect(result.count, 3);
      expect(result.rows.length, 1);
      final expected = switch (order) {
        HistoryOrder.oldest => 'Zebra',
        HistoryOrder.lowest => 'Beta',
        _ => 'Alpha',
      };
      expect(result.rows.first['note'], expected);
      expect(result.income, 50001);
      expect(result.expense, 50002);
    }
    final ranged = await db.searchHistory(
      const HistoryScope(minimum: 30001, maximum: 30001),
    );
    expect(ranged.rows.single['note'], 'Zebra');
    expect(ranged.expense, 30001);
    expect(
      (await db.searchHistory(const HistoryScope(query: '300.01'))).count,
      1,
    );
    expect(
      (await db.searchHistory(const HistoryScope(query: 'College', label: 1)))
          .count,
      1,
    );
    final days = await db.cashFlowDays(
      start: DateTime(2026),
      end: DateTime(2027),
      minimum: 30001,
      maximum: 30001,
    );
    expect(days.single['expense'], 30001);
    final csv = exportHistoryRows(ranged.rows);
    expect(csv, contains('300.01'));
    expect(csv, contains('College'));
    expect(csv, contains('Zebra'));
    expect(csv, isNot(contains('Alpha')));
  });

  test(
    'deleting a label removes icon metadata, never its financial records',
    () async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Bank', 100000);
      await db.saveGroup(label: true, name: 'Family', color: 2);
      await db.setting('label_icon_1', '3');
      await db.post('expense', 10001, 1, category: 1, labels: {1});
      await db.deleteLabel(1);
      expect((await db.history()).single['amount'], 10001);
      expect(
        await db.rows("SELECT * FROM settings WHERE key='label_icon_1'"),
        isEmpty,
      );
    },
  );

  testWidgets(
    'first launch welcomes once, completion is persistent, setup remains available',
    (tester) async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      Widget app() => ProviderScope(
        overrides: [ledger.overrideWithValue(db)],
        child: const Paisaro(),
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Get Started'));
      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), '  Ananya  ');
      await tester.pump();
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Synthetic bank');
      await tester.tap(find.text('Create first account').last);
      await tester.pumpAndSettle();
      expect(find.text('Total balance'), findsOneWidget);
      expect(
        (await db.rows(
          "SELECT value FROM settings WHERE key='welcome_completed'",
        )).single['value'],
        'true',
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsNothing);
      expect(find.text('Total balance'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'existing accounts bypass welcome without touching money or history',
    (tester) async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await discovery.seed(db);
      final before = await db.rows(
        'SELECT * FROM entries ORDER BY event,account',
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [ledger.overrideWithValue(db)],
          child: const Paisaro(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsNothing);
      expect(
        await db.rows('SELECT * FROM entries ORDER BY event,account'),
        before,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'transaction form can create a colored icon label and select it immediately',
    (tester) async {
      List<Map<String, dynamic>>? notifiedLabels;
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Bank', 100000);
      await tester.pumpWidget(
        discovery.host(
          TransactionComposer(
            db: db,
            accounts: await db.rows('SELECT * FROM accounts'),
            categories: await db.rows('SELECT * FROM categories'),
            labels: const [],
            onLabelsChanged: (rows) => notifiedLabels = rows,
            category: (v) => v,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Add label'));
      await tester.tap(find.text('Add label'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add label').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Hostel');
      await tester.tap(find.byIcon(labelIcons[1]).last);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.text('Labels').last)).pop();
      await tester.pumpAndSettle();
      expect(find.text('Hostel'), findsOneWidget);
      expect(
        (await db.rows("SELECT value FROM settings WHERE key='label_icon_1'"))
            .single['value'],
        '1',
      );
      expect(
        await db.history(),
        isEmpty,
      ); // Creating metadata never submits a transaction.
      expect(notifiedLabels?.single['name'], 'Hostel');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final locale in ['en', 'hi']) {
    testWidgets('welcome at 320px, 2x text, reduced motion ($locale)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.pumpWidget(
        discovery.host(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 800),
              textScaler: TextScaler.linear(2),
              disableAnimations: true,
            ),
            child: ProfilePage(db: db, onContinue: () async {}),
          ),
          locale: locale,
          dark: true,
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byType(FilledButton),
        150,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
