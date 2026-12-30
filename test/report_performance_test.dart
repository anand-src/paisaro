import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/report_data.dart';
import 'package:paisaro/app/reports.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/money.dart';
import 'package:paisaro/l10n/app_localizations.dart';

class ReportReadCounter extends QueryInterceptor {
  int reads = 0;
  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    reads++;
    return executor.runSelect(statement, args);
  }
}

void main() {
  test(
    'report reuses the selected aggregation without duplicate reads',
    () async {
      final counter = ReportReadCounter();
      final db = Ledger(NativeDatabase.memory().interceptWith(counter));
      addTearDown(db.close);
      await db.account('Fixture', 0);
      await db.post('expense', 12345, 1, category: 1);
      final now = DateTime.now();
      final start = DateTime(now.year, now.month);
      final end = DateTime(now.year, now.month + 1);
      for (final group in ['day', 'category', 'account']) {
        counter.reads = 0;
        final result = await loadReportSnapshot(db, group, start, end);
        expect(
          counter.reads,
          5,
          reason: '$group must reuse its selected aggregation',
        );
        expect(result.expense, 12345);
        expect(result.rows, hasLength(1));
      }
    },
  );

  testWidgets('long report rows build lazily and remain reachable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Fixture', 0);
    final now = DateTime.now();
    for (var day = 1; day <= 28; day++) {
      await db.post(
        'expense',
        100 + day,
        1,
        category: 1,
        date: DateTime(now.year, now.month, day, 12),
      );
    }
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
          category: (v) => v,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daily'));
    await tester.pumpAndSettle();
    final chart = find.byKey(const ValueKey('report-bar'));
    await tester.ensureVisible(chart);
    await tester.pumpAndSettle();
    await tester.tap(chart);
    await tester.pumpAndSettle();
    expect(find.byType(CashFlowPage), findsOneWidget);
    final prefix =
        'report-row-day-${now.year}-${now.month.toString().padLeft(2, '0')}-';
    final oldest = find.byKey(ValueKey('${prefix}01'));
    // Daily selects today, so the chart's six day buckets end today and
    // the oldest shown bucket is five days earlier (never the 1st unless
    // today is the 6th). Long ranges are exercised separately below.
    final trendOldest = DateTime(now.year, now.month, now.day - 5);
    final trendOldestKey =
        'report-row-day-${trendOldest.year}-'
        '${trendOldest.month.toString().padLeft(2, '0')}-'
        '${trendOldest.day.toString().padLeft(2, '0')}';
    expect(find.byKey(ValueKey(trendOldestKey)), findsOneWidget);
    expect(tester.takeException(), isNull);
    final start = DateTime(now.year, now.month);
    final rows = await db.report(
      'day',
      start,
      DateTime(now.year, now.month + 1),
    );
    expect(rows, hasLength(28));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp(
        theme: Brand.theme(Brightness.light),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: CashFlowPage(
          range: DateTimeRange(
            start: start,
            end: DateTime(now.year, now.month, 28),
          ),
          group: 'day',
          rows: rows,
          money: rupees,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(oldest, findsNothing);
    final scrollable = find
        .descendant(
          of: find.byType(CashFlowPage),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byKey(ValueKey('${prefix}28')),
      250,
      scrollable: scrollable,
    );
    await tester.scrollUntilVisible(
      oldest,
      300,
      scrollable: scrollable,
      maxScrolls: 30,
    );
    await tester.pumpAndSettle();
    expect(oldest.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
