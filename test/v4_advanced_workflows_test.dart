import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/budgets.dart';
import 'package:paisaro/app/account_widgets.dart';
import 'package:paisaro/app/data_tools.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/groups.dart';
import 'package:paisaro/app/group_appearance.dart';
import 'package:paisaro/app/lending.dart';
import 'package:paisaro/app/loans.dart';
import 'package:paisaro/app/settings.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/money.dart';
import 'package:paisaro/l10n/app_localizations.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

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
    await tester.tap(find.text('Add budget').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '100.50');
    await tester.tap(find.text('Save budget'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect((await db.budgets(DateTime.now())).single['amount'], 10050);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Data Health Run again completes without a Future-valued setState',
    (tester) async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await mount(tester, DataHealthPage(db: db));
      await tester.tap(
        find
            .byWidgetPredicate((w) => w is GlassTap && w.label == 'Run again')
            .first,
      );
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
    await tester.tap(find.text('New record'));
    await tester.pumpAndSettle();
    // Amount is the first field, person the second, in the visible form.
    await tester.enterText(find.byType(TextField).first, '125.25');
    await tester.enterText(find.byType(TextField).at(1), 'Test person');
    await tester.tap(find.widgetWithText(GlassAction, 'Save record'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Save record'), findsNothing, reason: 'editor closes');
    expect((await db.rows('SELECT COUNT(*) n FROM ious')).single['n'], 1);

    await tester.tap(find.widgetWithText(AccountCell, 'Test person'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(GlassAction, 'Record repayment'));
    await tester.tap(find.widgetWithText(GlassAction, 'Record repayment'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '25.00');
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate((w) => w is GlassAction && w.text.startsWith('Record ₹')),
    );
    await tester.pumpAndSettle();
    expect(
      (await db.rows('SELECT remaining FROM iou_balances')).single['remaining'],
      10025,
    );

    await tester.tap(find.widgetWithText(GlassAction, 'Record repayment'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settle in full'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate((w) => w is GlassAction && w.text.startsWith('Record ₹')),
    );
    await tester.pumpAndSettle();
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
      await tester.tap(find.text('Add loan'));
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
      await tester.tap(
        find
            .byWidgetPredicate(
              (w) =>
                  w is GlassTap &&
                  w.label == (labels ? 'Add label' : 'Add category'),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).first,
        labels ? 'Work' : 'Fuel',
      );
      if (!labels) {
        await tester.ensureVisible(find.byIcon(labelIcons[3]).first);
        await tester.tap(find.byIcon(labelIcons[3]).first);
      }
      await save(tester);
    }
    expect(
      (await db.rows("SELECT symbol FROM categories WHERE name='Fuel'"))
          .single['symbol'],
      3,
    );
    expect(
      (await db.rows("SELECT name FROM labels WHERE name='Work'")).length,
      1,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
