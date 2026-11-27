import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/flows.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/l10n/app_localizations.dart';

void main() {
  for (final kind in ['expense', 'income', 'transfer']) {
    testWidgets('V4 $kind validates and commits exactly one paise once', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(412, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Bank', 10000);
      await db.account('Cash', 0, kind: 'Cash');
      final accounts = await db.rows('SELECT * FROM accounts');
      final categories = await db.rows('SELECT * FROM categories');
      await tester.pumpWidget(
        MaterialApp(
          theme: Brand.theme(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () => showPaisaroSheet<bool>(
                  context: context,
                  builder: (_) => TransactionComposer(
                    db: db,
                    accounts: accounts,
                    categories: categories,
                    labels: const [],
                    category: (s) => s,
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final type = kind[0].toUpperCase() + kind.substring(1);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('transaction-amount')))
            .decoration!
            .hintStyle!
            .fontSize,
        40,
      );
      await tester.tap(find.text(type).first);
      await tester.pumpAndSettle();
      final save = find.widgetWithText(FilledButton, 'Save $type');
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      await tester.enterText(
        find.byKey(const ValueKey('transaction-amount')),
        '0.001',
      );
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      await tester.enterText(
        find.byKey(const ValueKey('transaction-amount')),
        '0.01',
      );
      final chip = find.widgetWithText(
        ChoiceChip,
        kind == 'transfer'
            ? 'Cash'
            : kind == 'income'
            ? 'Salary'
            : 'Food & Dining',
      );
      await tester.ensureVisible(chip.last);
      await tester.tap(chip.last);
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
      await tester.tap(save);
      await tester.pumpAndSettle();
      final history = await db.history();
      expect(history.length, 1);
      expect(history.single['amount'], 1);
      expect(history.single['kind'], kind);
      expect(tester.takeException(), isNull);
    });
  }
}
