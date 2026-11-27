import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/budgets.dart';
import 'package:paisaro/app/data_tools.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/groups.dart';
import 'package:paisaro/app/lending.dart';
import 'package:paisaro/app/loans.dart';
import 'package:paisaro/app/settings.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/money.dart';
import 'package:paisaro/l10n/app_localizations.dart';

void main() {
  Future<void> mount(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(390, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          key: UniqueKey(),
          theme: Brand.theme(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: page,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String label, String value) async {
    final field = find.widgetWithText(TextFormField, label).first;
    await tester.ensureVisible(field);
    await tester.enterText(field, value);
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(FilledButton, 'Save').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  testWidgets('budget create uses exact paise through the visible form', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await mount(tester, Budgets(db: db, category: (s) => s, money: rupees));
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await enter(tester, 'Monthly limit', '100.50');
    await save(tester);
    expect((await db.budgets(DateTime.now())).single['amount'], 10050);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Data Health Run again completes without a Future-valued setState',
    (tester) async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await mount(tester, DataHealthPage(db: db));
      await tester.tap(find.byTooltip('Run again'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('opaque navigation preference survives Settings reopening', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 10000);
    final accounts = await db.rows('SELECT * FROM accounts');
    Widget settings() => SettingsPage(
      db: db,
      accounts: accounts,
      hidden: false,
      money: rupees,
      category: (s) => s,
      onChanged: () async {},
    );
    await mount(tester, settings());
    final toggle = find.widgetWithText(SwitchListTile, 'Opaque navigation');
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(
      (await db.rows(
        "SELECT value FROM settings WHERE key='opaque_navigation'",
      )).single['value'],
      'true',
    );
    await mount(tester, settings());
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('lending create, partial repayment and settle-in-full forms', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 100000);
    await mount(tester, LendingPage(db: db, money: rupees));
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await enter(tester, 'Person', 'Test person');
    await enter(tester, 'Amount', '125.25');
    await save(tester);
    await tester.tap(find.text('Test person'));
    await tester.pumpAndSettle();
    final repayment = find.widgetWithText(FilledButton, 'Repayment');
    await tester.ensureVisible(repayment);
    await tester.tap(repayment);
    await tester.pumpAndSettle();
    await enter(tester, 'Amount', '25.00');
    await save(tester);
    expect(
      (await db.rows('SELECT remaining FROM iou_balances')).single['remaining'],
      10025,
    );
    final settle = find.widgetWithText(OutlinedButton, 'Settle in full');
    await tester.ensureVisible(settle);
    await tester.tap(settle);
    await tester.pumpAndSettle();
    await save(tester);
    expect(
      (await db.rows('SELECT remaining FROM iou_balances')).single['remaining'],
      0,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'loan setup and next installment payment preserve principal accounting',
    (tester) async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Bank', 100000);
      await mount(tester, LoansPage(db: db, money: rupees));
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      for (final entry in {
        0: 'Study',
        1: 'Local lender',
        2: '1200',
        3: '0',
        4: '12',
      }.entries) {
        await tester.ensureVisible(fields.at(entry.key));
        await tester.enterText(fields.at(entry.key), entry.value);
      }
      await save(tester);
      expect(
        (await db.rows('SELECT COUNT(*) n FROM installments')).single['n'],
        12,
      );
      await tester.tap(find.text('Study'));
      await tester.pumpAndSettle();
      final pay = find.widgetWithText(FilledButton, 'Record installment');
      await tester.ensureVisible(pay);
      await tester.tap(pay);
      await tester.pumpAndSettle();
      await save(tester);
      expect(
        (await db.rows(
          'SELECT COUNT(*) n FROM installments WHERE paid IS NOT NULL',
        )).single['n'],
        1,
      );
      expect(
        (await db.rows("SELECT COUNT(*) n FROM events WHERE kind='expense'"))
            .single['n'],
        0,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('custom category and label visible creation forms', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    for (final labels in [false, true]) {
      await mount(
        tester,
        GroupsPage(db: db, labels: labels, hidden: false, category: (s) => s),
      );
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).first,
        labels ? 'Work' : 'Fuel',
      );
      if (!labels) await tester.tap(find.byTooltip('Transport'));
      await save(tester);
    }
    expect(
      (await db.rows("SELECT icon FROM categories WHERE name='Fuel'"))
          .single['icon'],
      3,
    );
    expect(
      (await db.rows("SELECT name FROM labels WHERE name='Work'")).length,
      1,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
