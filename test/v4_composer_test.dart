import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/flows.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/l10n/app_localizations.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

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
      if (kind != 'expense') {
        await tester.tap(find.text(type).first);
        await tester.pumpAndSettle();
      }
      final field = find.byKey(const ValueKey('transaction-amount'));
      expect(field, findsOneWidget);
      expect(find.byType(GlassKeypad), findsNothing);
      final saveText = find.text('Save $kind');
      GlassAction action() => tester.widget<GlassAction>(
        find.ancestor(of: saveText, matching: find.byType(GlassAction)),
      );
      expect(action().onPressed, isNull);
      // Three paise places are rejected by the formatter: no rounding, no
      // silent conversion to 10x.
      await tester.enterText(field, '0.001');
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, isNot('0.001'));
      expect(action().onPressed, isNull);
      await tester.enterText(field, '0.01');
      await tester.pumpAndSettle();
      if (kind == 'transfer') {
        await tester.tap(find.text('Destination'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(GlassCell, 'Cash').last);
        await tester.pumpAndSettle();
      } else {
        final name = kind == 'income' ? 'Salary' : 'Food & Dining';
        final category = find.descendant(
          of: find.byType(GlassCategories),
          matching: find.text(name),
        );
        await tester.ensureVisible(category);
        await tester.tap(category);
        await tester.pumpAndSettle();
      }
      expect(action().onPressed, isNotNull);
      await tester.tap(saveText);
      await tester.pumpAndSettle();
      final history = await db.history();
      expect(history.length, 1);
      expect(history.single['amount'], 1);
      expect(history.single['kind'], kind);
      expect(tester.takeException(), isNull);
    });
  }
}
