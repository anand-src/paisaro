import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/flows.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/l10n/app_localizations.dart';

void main() {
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
    final savings = find.widgetWithText(ChoiceChip, 'Savings account');
    await tester.ensureVisible(savings);
    await tester.tap(savings);
    await enter('account-opening', '1234.56');
    await enter('account-holder', 'Test holder');
    await enter('account-last-four', '5678');
    await tester.ensureVisible(find.byTooltip('Primary color 3'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Primary color 3'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Accent color 5'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Accent color 5'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save Account'));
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
      ['Savings', 'Test holder', '5678', 2, 4],
    );
    expect(await db.eligibleBalance(), 123456);
    await show(row);
    await enter('account-holder', 'Updated holder');
    final excluded = find.widgetWithText(
      SwitchListTile,
      'Exclude from total balance',
    );
    await tester.ensureVisible(excluded);
    await tester.tap(excluded);
    await tester.tap(find.widgetWithText(FilledButton, 'Save Account'));
    await tester.pumpAndSettle();
    row = (await db.rows('SELECT * FROM accounts')).single;
    expect(row['holder'], 'Updated holder');
    expect(await db.eligibleBalance(), 0);
    expect((await db.rows('SELECT COUNT(*) n FROM events')).single['n'], 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
