import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/budgets.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/flows.dart';
import 'package:paisaro/app/label_editor.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/money.dart';
import 'package:paisaro/l10n/app_localizations.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

Widget host(Widget child) => MaterialApp(
  theme: Brand.theme(Brightness.light),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: child,
);

void main() {
  for (final width in [320, 360, 393, 411, 600]) {
    for (final locale in ['en', 'hi']) {
      for (final dark in [false, true]) {
        testWidgets(
          'group editor $width $locale dark=$dark with scaled keyboard',
          (tester) async {
            final db = Ledger(NativeDatabase.memory());
            addTearDown(db.close);
            tester.view.physicalSize = Size(width.toDouble(), 850);
            tester.view.devicePixelRatio = 1;
            tester.view.viewInsets = const FakeViewPadding(bottom: 260);
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            addTearDown(tester.view.resetViewInsets);
            await tester.pumpWidget(
              MaterialApp(
                theme: Brand.theme(dark ? Brightness.dark : Brightness.light),
                locale: Locale(locale),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: const TextScaler.linear(2),
                    disableAnimations: true,
                  ),
                  child: child!,
                ),
                home: Builder(
                  builder: (context) => Scaffold(
                    body: FilledButton(
                      onPressed: () => editFinanceGroup(
                        context,
                        db,
                        categoryKind: 'expense',
                      ),
                      child: const Text('Open'),
                    ),
                  ),
                ),
              ),
            );
            await tester.tap(find.text('Open'));
            await tester.pumpAndSettle();
            await tester.enterText(
              find.byType(TextFormField),
              'A long category name / घर के रोज़मर्रा के खर्च',
            );
            await tester.pumpAndSettle();
            final s = AppLocalizations.of(
              tester.element(find.byType(TextFormField).first),
            );
            // The style controls are inline now (no ExpansionTile/Slider).
            await tester.scrollUntilVisible(
              find.text(s.icon),
              300,
              maxScrolls: 30,
              scrollable: find.byType(Scrollable).first,
            );
            await tester.pumpAndSettle();
            expect(find.text(s.icon), findsWidgets);
            await tester.tap(find.byIcon(labelIcons[1]).first);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox.shrink());
          },
        );
      }
    }
  }

  testWidgets(
    'edit a recurring budget from a later month updates the same row',
    (tester) async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      final now = DateTime.now();
      await db.setBudget(1, DateTime(now.year, now.month - 1), 10000, true);
      final original = (await db.budgets(now)).single;
      await tester.pumpWidget(
        host(Budgets(db: db, category: (name) => name, money: rupees)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Food & Dining').first);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byWidgetPredicate((w) => w is GlassTap && w.label == 'Edit'),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        '100.00',
      );
      await tester.enterText(find.byType(TextField).first, '250.50');
      await tester.tap(find.text('Save budget'));
      await tester.pumpAndSettle();
      final records = await db.rows('SELECT * FROM budgets');
      expect(records, hasLength(1));
      expect(records.single['id'], original['id']);
      expect(records.single['month'], original['month']);
      expect(records.single['amount'], 25050);
      expect(find.text('₹250.50'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'category and label creation preserve and select transaction draft',
    (tester) async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Cash', 0);
      tester.view.physicalSize = const Size(393, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        host(
          Scaffold(
            body: TransactionComposer(
              db: db,
              accounts: await db.rows('SELECT * FROM accounts'),
              categories: await db.rows('SELECT * FROM categories'),
              labels: const [],
              category: (name) => name,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final amount = find.byKey(const ValueKey('transaction-amount'));
      await tester.enterText(amount, '123.45');
      // Full category picker -> create -> save -> back in the composer.
      await tester.tap(find.text('View all').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add category'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Test groceries');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(amount).controller!.text, '123.45');
      expect(find.text('Test groceries'), findsWidgets);

      // Create a label from the label sheet.
      await tester.tap(find.text('Add label'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add label').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Trip');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('Trip'), findsWidgets);
      Navigator.of(tester.element(find.byType(BottomSheet).last)).pop();
      await tester.pumpAndSettle();

      // Cancelling a new category keeps the draft and the current selection.
      await tester.tap(find.text('View all').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add category'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Canceled category');
      await tester.tap(find.bySemanticsLabel('Back').last);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(amount).controller!.text, '123.45');
      expect(find.text('Canceled category'), findsNothing);
      expect(find.text('Test groceries'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
