import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/account_widgets.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/report_data.dart';
import 'package:paisaro/app/reports.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/money.dart';
import 'package:paisaro/l10n/app_localizations.dart';

class FailingReportLedger extends Ledger {
  FailingReportLedger() : super(NativeDatabase.memory());
  bool fail = true;

  @override
  Future<List<Map<String, dynamic>>> report(
    String group,
    DateTime start,
    DateTime end, {
    int? account,
  }) {
    if (fail) return Future.error(StateError('read failed'));
    return super.report(group, start, end, account: account);
  }
}

void main() {
  test(
    'report snapshot respects account scope and excludes transfers',
    () async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Bank', 100000);
      await db.account('UPI', 0, kind: 'UPI', bankId: 1);
      await db.account('Cash', 0, kind: 'Cash');
      final day = DateTime(2026, 11, 12, 12);
      await db.post('income', 100000, 1, category: 14, date: day);
      await db.post('expense', 25000, 2, category: 1, date: day);
      await db.post('expense', 10000, 3, category: 2, date: day);
      await db.post('transfer', 1000, 1, destination: 3, date: day);
      final start = DateTime(2026, 11), end = DateTime(2026, 12);
      final all = await loadReportSnapshot(db, 'day', start, end);
      expect(all.count, 3);
      expect(all.expenseCount, 2);
      expect(all.income, 100000);
      expect(all.expense, 35000);
      expect(all.largest?['amount'], 25000);
      expect(
        all.categories.fold<int>(0, (sum, r) => sum + (r['expense'] as int)),
        35000,
      );
      final bank = await loadReportSnapshot(
        db,
        'month',
        start,
        end,
        account: 1,
      );
      expect(bank.count, 2);
      expect(bank.income, 100000);
      expect(bank.expense, 25000);
      final cash = await loadReportSnapshot(
        db,
        'month',
        start,
        end,
        account: 3,
      );
      expect(cash.count, 1);
      expect(cash.income, 0);
      expect(cash.expense, 10000);
      expect(reportRoundedAverage(5, 2), 3);
      expect(reportRoundedAverage(9007199254740993, 3), 3002399751580331);
      expect(
        reportElapsedDays(
          start,
          DateTime(2026, 11, 30),
          DateTime(2026, 11, 12),
        ),
        12,
      );
      expect(
        reportElapsedDays(DateTime(2026, 12), DateTime(2026, 12, 31), day),
        0,
      );
    },
  );

  testWidgets(
    'account filter refreshes insights and hidden amounts stay masked',
    (tester) async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Bank', 0);
      await db.account('Cash', 0, kind: 'Cash');
      await db.post('income', 100000, 1, category: 14);
      await db.post('expense', 25000, 2, category: 1);
      final accounts = await db.rows('SELECT * FROM accounts');
      Widget page(String Function(int) money) => MaterialApp(
        theme: Brand.theme(Brightness.light),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Reports(
          db: db,
          accounts: accounts,
          money: money,
          category: (name) => name,
        ),
      );
      await tester.pumpWidget(page(rupees));
      await tester.pumpAndSettle();
      expect(find.text('₹1,000.00'), findsWidgets);
      await tester.tap(find.bySemanticsLabel('Filters'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cash').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();
      expect(find.text('₹1,000.00'), findsNothing);
      expect(find.text('1 transaction'), findsWidgets);
      expect(find.text('₹250.00'), findsWidgets);
      final typeFilter = find.text('Category breakdown');
      await tester.scrollUntilVisible(typeFilter, 160);
      await tester.pumpAndSettle();
      await tester.tap(typeFilter);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Income').last);
      await tester.pumpAndSettle();
      expect(find.text('No breakdown for this period'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.pumpWidget(page((_) => '••••'));
      await tester.pumpAndSettle();
      expect(find.text('₹250.00'), findsNothing);
      expect(find.text('••••'), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('breakdown drill-down follows the selected kind and signs', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 0);
    await db.account('Cash', 0, kind: 'Cash');
    await db.post('income', 100000, 1, category: 14);
    await db.post('expense', 25000, 1, category: 1);
    await db.post('transfer', 5000, 1, destination: 2);
    final accounts = await db.rows('SELECT * FROM accounts');
    await tester.pumpWidget(
      MaterialApp(
        theme: Brand.theme(Brightness.light),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Reports(
          db: db,
          accounts: accounts,
          money: rupees,
          category: (name) => name,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Category breakdown'), 160);
    await tester.tap(find.text('Category breakdown'));
    await tester.pumpAndSettle();

    // Expenses: one row, signed negative, and never the transfer.
    await tester.tap(find.text('View transactions'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountCell), findsOneWidget);
    expect(find.text('−₹250.00'), findsOneWidget);
    expect(find.text('−₹50.00'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    // Income: the same page must switch to income and use a plus sign.
    await tester.tap(find.text('Income').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('View transactions'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountCell), findsOneWidget);
    expect(find.text('+₹1,000.00'), findsOneWidget);
    expect(find.text('−₹250.00'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('failed report can retry into an empty state', (tester) async {
    final db = FailingReportLedger();
    addTearDown(db.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: Brand.theme(Brightness.light),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Reports(
          db: db,
          accounts: const [],
          money: rupees,
          category: (name) => name,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Unable to load the report.'), findsOneWidget);
    db.fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Quick Insights'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('No breakdown for this period'),
      160,
    );
    expect(find.text('No breakdown for this period'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final language in ['en', 'hi']) {
    for (final dark in [false, true]) {
      testWidgets(
        'reports chart and insights at 320dp, 2x, $language dark=$dark',
        (tester) async {
          tester.view.physicalSize = const Size(320, 1000);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final db = Ledger(NativeDatabase.memory());
          addTearDown(db.close);
          await db.account('Fixture', 0);
          await db.post('expense', 50000, 1, category: 1);
          final accounts = await db.rows('SELECT * FROM accounts');
          await tester.pumpWidget(
            MaterialApp(
              theme: Brand.theme(dark ? Brightness.dark : Brightness.light),
              locale: Locale(language),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: Reports(
                db: db,
                accounts: accounts,
                money: rupees,
                category: (name) => name,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.text(language == 'hi' ? 'त्वरित जानकारी' : 'Quick Insights'),
            findsOneWidget,
          );
          expect(
            find.text(language == 'hi' ? 'बचत दर' : 'Savings rate'),
            findsOneWidget,
          );
          expect(find.text('—'), findsWidgets);
          final chart = find.byKey(const ValueKey('report-bar'));
          await tester.ensureVisible(chart);
          await tester.pumpAndSettle();
          expect(chart, findsOneWidget);
          final s = AppLocalizations.of(tester.element(find.byType(Reports)));
          await tester.tap(find.bySemanticsLabel(s.filters));
          await tester.pumpAndSettle();
          final toggle = find.text(
            language == 'hi' ? 'लाइन चार्ट' : 'Line chart',
          );
          await tester.ensureVisible(toggle);
          await tester.pumpAndSettle();
          await tester.tap(toggle);
          await tester.pumpAndSettle();
          await tester.tap(find.text(s.applyFilters));
          await tester.pumpAndSettle();
          expect(find.byKey(const ValueKey('report-line')), findsOneWidget);
          final breakdown = find.text('Category breakdown');
          await tester.scrollUntilVisible(breakdown, 160);
          await tester.tap(breakdown);
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey('report-breakdown')),
            findsOneWidget,
          );
          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    }
  }
}
