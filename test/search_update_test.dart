import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/flows.dart';
import 'package:paisaro/app/search_discovery.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/l10n/app_localizations.dart';

Future<void> seed(Ledger db) async {
  final now = DateTime.now();
  await db.account('Checking', 1000000);
  await db.account('Cash', 10000, kind: 'Cash');
  await db.saveGroup(label: true, name: 'Work trip', color: 1);
  await db.post('income', 16900, 1, category: 14);
  await db.post(
    'expense',
    23800,
    1,
    category: 1,
    note: 'Morning coffee',
    labels: {1},
  );
  await db.post('transfer', 5000, 1, destination: 2, labels: {1});
  await db.post(
    'expense',
    100,
    1,
    category: 1,
    date: DateTime(now.year, now.month - 1, 15),
  );
}

Widget host(Widget child, {String locale = 'en', bool dark = false}) =>
    MaterialApp(
      theme: Brand.theme(dark ? Brightness.dark : Brightness.light),
      locale: Locale(locale),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    );

SearchDiscoveryPage page(
  Ledger db, {
  int revision = 0,
  bool hidden = false,
  void Function(FilterDraft)? onViewAll,
  void Function(Map<String, dynamic>)? onTransaction,
}) => SearchDiscoveryPage(
  db: db,
  hidden: hidden,
  revision: revision,
  accounts: const [],
  categories: const [],
  labels: const [],
  categoryName: (v) => v,
  eventType: (v) => v,
  onTransaction: onTransaction ?? (_) {},
  onViewAll: onViewAll ?? (_) {},
);

void main() {
  testWidgets('search keeps the overview without the export action', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await seed(db);
    await tester.pumpWidget(host(page(db)));
    await tester.pumpAndSettle();
    expect(find.text('Export CSV'), findsNothing);
    expect(find.textContaining('Net cash flow'), findsOneWidget);
    expect(find.text('+₹169.00'), findsOneWidget);
    expect(find.text('−₹238.00'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  test('full period totals and daily series exclude transfers/opening and preserve search predicates', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await seed(db);
    final range = discoveryRange(DiscoveryPeriod.thisMonth, DateTime.now());
    final end = DateTime(range.end.year, range.end.month, range.end.day + 1);
    final days = await db.cashFlowDays(start: range.start, end: end);
    expect(days.fold<int>(0, (n, r) => n + (r['income'] as int)), 16900);
    expect(days.fold<int>(0, (n, r) => n + (r['expense'] as int)), 23800);
    for (final query in [
      'Morning',
      '238.00',
      'Food & Dining',
      'Checking',
      'Work trip',
    ]) {
      final matches = await db.history(
        query: query,
        start: range.start,
        end: end,
      );
      expect(matches, isNotEmpty, reason: query);
      final totals = await db.cashFlowDays(
        query: query,
        start: range.start,
        end: end,
      );
      expect(
        totals.fold<int>(0, (n, r) => n + (r['expense'] as int)),
        23800,
        reason: query,
      );
    }
    expect(
      (await db.history(label: 1))
          .every((r) => r['label_names'] == 'Work trip'),
      isTrue,
    );
    for (var i = 0; i < 35; i++) {
      await db.post('expense', 1, 1, category: 1);
    }
    final full = await db.cashFlowDays(start: range.start, end: end);
    expect(full.fold<int>(0, (n, r) => n + (r['expense'] as int)), 23835);
    expect(
      await db.history(start: range.start, end: end, limit: 10),
      hasLength(10),
    );
  });
  test(
    'calendar ranges and real bins include zero days with no synthetic values',
    () {
      expect(
        discoveryRange(DiscoveryPeriod.lastMonth, DateTime(2026, 1, 5)).start,
        DateTime(2025, 12),
      );
      final week = discoveryRange(
        DiscoveryPeriod.thisWeek,
        DateTime(2026, 1, 1),
      );
      expect(week.start, DateTime(2025, 12, 29));
      expect(week.end, DateTime(2026, 1, 4));
      final range = DateTimeRange(
        start: DateTime(2026, 1, 1),
        end: DateTime(2026, 1, 3),
      );
      expect(
        discoverySeries(
          [
            {'day': '2026-01-02', 'income': 123},
          ],
          range,
          'income',
        ),
        [0, 123, 0],
      );
      final long = DateTimeRange(start: DateTime(2020), end: DateTime(2026));
      final series = discoverySeries(
        [
          {'day': '2022-01-02', 'expense': 123},
        ],
        long,
        'expense',
      );
      expect(series.length, 32);
      expect(series.fold<int>(0, (a, b) => a + b), 123);
    },
  );
  testWidgets(
    'Search displays overview, debounces search/clear, changes period and passes View All scope',
    (tester) async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await seed(db);
      FilterDraft? selected;
      Map<String, dynamic>? tapped;
      await tester.pumpWidget(
        host(
          page(
            db,
            onViewAll: (draft) => selected = draft,
            onTransaction: (r) => tapped = r,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Net cash flow'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Actual income or expense by date')),
        findsNothing,
      );
      expect(find.byType(SearchResultCell), findsNWidgets(3));
      expect(find.text('Total balance'), findsNothing);
      expect(find.text('+₹169.00'), findsOneWidget);
      expect(find.text('−₹238.00'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('discovery-search')),
        'coffee',
      );
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.byType(SearchResultCell), findsOneWidget);
      expect(find.textContaining('1 matches'), findsOneWidget);
      await tester.tap(find.byType(SearchResultCell));
      expect(tapped?['note'], 'Morning coffee');
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('discovery-search')))
            .focusNode!
            .hasFocus,
        isFalse,
      );
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.byType(SearchResultCell), findsNWidgets(3));
      await tester.tap(find.byTooltip('Period'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Previous month').last);
      await tester.pumpAndSettle();
      expect(find.byType(SearchResultCell), findsOneWidget);
      expect(find.text('−₹1.00'), findsNWidgets(2));
      await tester.ensureVisible(find.text('View all')); await tester.pumpAndSettle(); await tester.tap(find.text('View all'));
      expect(
        selected?.range?.start,
        DateTime(DateTime.now().year, DateTime.now().month - 1),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'overview refreshes after mutations when parent revision changes',
    (tester) async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await seed(db);
      await tester.pumpWidget(host(page(db)));
      await tester.pumpAndSettle();
      await db.post('income', 10000, 1, category: 14);
      await tester.pumpWidget(host(page(db, revision: 1)));
      await tester.pumpAndSettle();
      expect(find.text('+₹31.00'), findsOneWidget);
      final event = (await db.history(kind: 'income')).first;
      await db.remove(event['id'] as int);
      await tester.pumpWidget(host(page(db, revision: 2)));
      await tester.pumpAndSettle();
      expect(find.text('+₹169.00'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  for (final width in [320, 360, 390, 412, 480]) {
    for (final locale in ['en', 'hi']) {
      for (final dark in [false, true]) {
        testWidgets('discovery and compact rows $width $locale dark=$dark 2x', (
          tester,
        ) async {
          tester.view.physicalSize = Size(width.toDouble(), 1000);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final db = Ledger(NativeDatabase.memory());
          addTearDown(db.close);
          await seed(db);
          await db.post(
            'expense',
            123456789012345,
            1,
            category: 1,
            note: 'An exceptionally long transaction name that must not overlap a large financial amount',
            labels: {1},
          );
          await tester.pumpWidget(host(page(db), locale: locale, dark: dark));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.drag(find.byType(ListView), const Offset(0, -700));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(
            host(
              page(db, hidden: true, revision: 1),
              locale: locale,
              dark: dark,
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('₹169.00'), findsNothing);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        });
      }
    }
  }
}
