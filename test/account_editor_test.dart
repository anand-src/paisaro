import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/flows.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/l10n/app_localizations.dart';

void main() {
  test(
    'balance corrections preserve transactions and income reports',
    () async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Cash', 10000, kind: 'Cash');
      final account =
          (await db.rows('SELECT id FROM accounts')).single['id'] as int;
      Future<void> correct(int value) => db.updateAccount(
        account,
        'Cash',
        archived: false,
        included: true,
        preferred: true,
        correctedBalance: value,
      );
      await correct(15000);
      await correct(15000);
      await correct(2500);
      final rows = await db.rows('SELECT kind,amount FROM events ORDER BY id');
      expect(rows.map((row) => row['kind']), [
        'opening',
        'adjustment_up',
        'adjustment_down',
      ]);
      expect(
        (await db.rows('SELECT SUM(delta) value FROM entries')).single['value'],
        2500,
      );
      expect(
        await db.report('account', DateTime(2000), DateTime(2100)),
        isEmpty,
      );
      await expectLater(correct(-1), throwsFormatException);
      expect(
        (await db.rows('SELECT SUM(delta) value FROM entries')).single['value'],
        2500,
      );
    },
  );

  testWidgets('create and edit real account metadata, colors and eligibility', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    Future<void> show([Map<String, dynamic>? row]) async {
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          theme: Brand.theme(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () => showPaisaroSheet<bool>(
                  context: context,
                  builder: (_) =>
                      AccountComposer(db: db, accounts: const [], row: row),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    Future<void> enter(String key, String text) async {
      final field = find.byKey(ValueKey(key));
      await tester.ensureVisible(field);
      await tester.enterText(field, text);
      await tester.pumpAndSettle();
    }

    await show();
    await enter('account-name', 'Savings for a rainy day');
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    final savings = find.text('Savings account').last;
    await tester.ensureVisible(savings);
    await tester.tap(savings);
    await tester.pumpAndSettle();
    await enter('account-opening', '1234.56');
    await enter('account-holder', 'Test holder');
    await enter('account-last-four', '5678');
    await tester.ensureVisible(find.bySemanticsLabel('Colour 3'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Colour 3'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Account'));
    await tester.pumpAndSettle();
    var row = (await db.rows('SELECT * FROM accounts')).single;
    expect(
      [
        row['kind'],
        row['holder'],
        row['last_four'],
        row['color'],
        row['accent'],
      ],
      ['Savings', 'Test holder', '5678', 2, 0],
    );
    expect(await db.eligibleBalance(), 123456);
    await show(row);
    await enter('account-holder', 'Updated holder');
    await enter('account-corrected-balance', '1000.00');
    final excluded = find.text('Exclude from total balance');
    await tester.ensureVisible(excluded);
    await tester.tap(find.byType(Switch).last); await tester.pumpAndSettle();
    await tester.tap(find.text('Save Account'));
    await tester.pumpAndSettle();
    row = (await db.rows('SELECT * FROM accounts')).single;
    expect(row['holder'], 'Updated holder');
    expect(await db.eligibleBalance(), 0);
    final events = await db.rows('SELECT kind,amount FROM events ORDER BY id');
    expect(events.map((e) => e['kind']), ['opening', 'adjustment_down']);
    expect(events.last['amount'], 23456);
    expect(
      (await db.rows('SELECT SUM(delta) n FROM entries')).single['n'],
      100000,
    );
    expect(
      (await db.rows(
        "SELECT COUNT(*) n FROM events WHERE kind IN ('income','expense')",
      )).single['n'],
      0,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
