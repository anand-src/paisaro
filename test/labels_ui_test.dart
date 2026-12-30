import 'package:paisaro_glass/paisaro_glass.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/labels.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/l10n/app_localizations.dart';

Widget host(Widget child, {String locale = 'en', bool dark = false}) =>
    MaterialApp(
      theme: Brand.theme(dark ? Brightness.dark : Brightness.light),
      locale: Locale(locale),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    );

Future<void> seed(Ledger db) async {
  await db.account('Bank', 100000);
  await db.account('Cash', 10000, kind: 'Cash');
  await db.saveGroup(label: true, name: 'Travel', color: 1);
  await db.saveGroup(label: true, name: 'Unused', color: 2);
  await db.post('income', 16900, 1, category: 14, labels: {1});
  await db.post(
    'expense',
    23800,
    1,
    category: 1,
    labels: {1},
    note: 'A very long expense description that cannot overlap the financial amount',
  );
  await db.post('transfer', 1200, 1, destination: 2, labels: {1});
  await db.post(
    'expense',
    100,
    1,
    category: 1,
    labels: {1},
    date: DateTime(2020, 1, 1),
  );
}

void main() {
  test('label overview includes unused tags, respects month boundaries and excludes transfers from net', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await seed(db);
    final now = DateTime.now();
    final current = await db.labelOverview(
      start: DateTime(now.year, now.month),
      end: DateTime(now.year, now.month + 1),
    );
    expect(current.first['n'], 3);
    expect(current.first['income'], 16900);
    expect(current.first['expense'], 23800);
    expect(current.last['n'], 0);
    final all = await db.labelOverview();
    expect(all.first['n'], 4);
    expect(all.first['expense'], 23900);
    final totals = await db.labelTotals(
      1,
      DateTime(now.year, now.month),
      DateTime(now.year, now.month + 1),
    );
    expect(totals['income_count'], 1);
    expect(totals['expense_count'], 1);
    final events = await db.rows('SELECT * FROM events');
    final entries = await db.rows('SELECT * FROM entries');
    await db.deleteLabel(1);
    expect(await db.rows('SELECT * FROM events'), events);
    expect(await db.rows('SELECT * FROM entries'), entries);
    expect(await db.rows('SELECT * FROM event_labels'), isEmpty);
    expect((await db.labelOverview()).single['name'], 'Unused');
  });
  test('calendar grouping handles week/year boundaries', () {
    expect(labelBucket(DateTime(2026, 1, 1), 1), DateTime(2025, 12, 29));
    expect(labelBucket(DateTime(2026, 12, 31), 2), DateTime(2026, 12));
    expect(labelBucket(DateTime(2026, 12, 31), 3), DateTime(2026));
  });
  testWidgets(
    'list/grid, scope, details periods, edit and confirmed label deletion work',
    (tester) async {
      tester.view.physicalSize = const Size(390, 950);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await seed(db);
      await tester.pumpWidget(
        host(LabelsPage(db: db, hidden: false, category: (v) => v)),
      );
      await tester.pumpAndSettle();
      expect(find.text('3 Transactions'), findsOneWidget);
      await tester.tap(find.byTooltip('Grid view'));
      await tester.pumpAndSettle();
      expect(find.byType(SliverGrid), findsOneWidget);
      await tester.tap(find.text('Overall'));
      await tester.pumpAndSettle();
      expect(find.text('4 Transactions'), findsOneWidget);
      await tester.tap(find.text('Travel'));
      await tester.pumpAndSettle();
      expect(find.text('Label details'), findsOneWidget);
      expect(find.text('−₹70.00'), findsWidgets);
      for (final period in ['Weekly', 'Monthly', 'Yearly', 'Daily']) {
        await tester.tap(find.widgetWithText(ChoiceChip, period));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.tap(find.widgetWithText(FilledButton, 'Edit'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Trips');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('Trips'), findsWidgets);
      await tester.tap(find.byTooltip('Delete label?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect((await db.labelOverview()).length, 2);
      await tester.tap(find.byTooltip('Delete label?'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect((await db.labelOverview()).length, 1);
      expect((await db.history()).length, 4);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets('add from label preselects its tag and opens existing composer', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await seed(db);
    await tester.pumpWidget(
      host(
        LabelDetailsPage(
          db: db,
          label: (await db.labelOverview()).first,
          hidden: false,
          category: (v) => v,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add transaction'));
    await tester.pumpAndSettle();
    final chip = find.descendant(of:find.byWidgetPredicate((w) => w is GlassTap && w.label == 'Labels'),matching:find.text('Travel'));
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    expect(chip, findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  for (final width in [320, 360, 390, 412, 480]) {
    for (final locale in ['en', 'hi']) {
      for (final dark in [false, true]) {
        testWidgets('labels $width $locale dark=$dark at 2x', (tester) async {
          tester.view.physicalSize = Size(width.toDouble(), 1000);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final db = Ledger(NativeDatabase.memory());
          addTearDown(db.close);
          await seed(db);
          await tester.pumpWidget(
            host(
              LabelsPage(db: db, hidden: true, category: (v) => v),
              locale: locale,
              dark: dark,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('₹169.00'), findsNothing);
          await tester.tap(find.text('Travel'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.drag(find.byType(ListView), const Offset(0, -600));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        });
      }
    }
  }
}
