import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/transaction_row.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/main.dart';

void main() {
  testWidgets(
    'create account, record and delete an expense, then switch to Hindi on a narrow screen',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [ledger.overrideWithValue(db)],
          child: const Paisaro(),
        ),
      );
      await tester.pumpAndSettle();

      // ---- onboarding creates starter accounts; another account is optional ----
      await tester.enterText(find.byType(TextFormField), 'Ananya');
      await tester.pump();
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accounts').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Add account'));
      await tester.pumpAndSettle();
      expect(find.text('Add account'), findsWidgets);
      await tester.enterText(find.byType(TextField).first, 'Everyday');
      await tester.ensureVisible(find.byKey(const ValueKey('account-opening')));
      await tester.enterText(
        find.byKey(const ValueKey('account-opening')),
        '1000.25',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save Account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Home').last);
      await tester.pumpAndSettle();
      expect(find.text('₹1,000.25'), findsOneWidget);

      // ---- balance privacy toggle ----
      await tester.tap(find.byTooltip('Toggle amounts'));
      await tester.pumpAndSettle();
      expect(find.text('₹1,000.25'), findsNothing);
      await tester.tap(find.byTooltip('Toggle amounts'));
      await tester.pumpAndSettle();
      expect(find.text('₹1,000.25'), findsOneWidget);

      // ---- record an expense through the bottom-sheet flow ----
      await tester.tap(find.byTooltip('Add transaction'));
      await tester.pumpAndSettle();
      expect(find.text('Add transaction'), findsWidgets);
      await tester.enterText(find.byType(TextField).first, '125');
      final categoryChip = find.widgetWithText(ChoiceChip, 'Food & Dining');
      await tester.ensureVisible(categoryChip);
      await tester.tap(categoryChip);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save Expense'));
      await tester.pumpAndSettle();
      expect(find.text('₹875.25'), findsOneWidget);
      final tile = find.descendant(
        of: find.byType(TransactionRow),
        matching: find.text('Food & Dining'),
      );
      expect(tile, findsOneWidget);

      // ---- details sheet, cancel then confirm delete ----
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Transaction actions'));
      await tester.pumpAndSettle();
      expect(find.text('Delete transaction'), findsOneWidget);
      await tester.tap(find.text('Delete transaction'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('₹875.25'), findsOneWidget);

      await tester.tap(tile);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Transaction actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete transaction'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('₹1,000.25'), findsOneWidget);
      expect(find.byType(TransactionRow), findsNothing);

      // ---- primary tabs and account-specific history ----
      await tester.tap(find.text('Accounts'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('account-page-3')));
      await tester.pumpAndSettle();
      expect(find.text('Everyday'), findsWidgets);
      final dynamic book = tester.state(find.byType(Book));
      expect(book.selectedAccount['name'], 'Everyday');

      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(find.text('No transactions in this period'), findsOneWidget);

      // ---- localization ----
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byTooltip('More'),
        -300,
        scrollable: find
            .descendant(
              of: find.byKey(const PageStorageKey('home')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.ensureVisible(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.text('Settings'),
        find.descendant(
          of: find.byKey(const PageStorageKey('more')),
          matching: find.byType(Scrollable),
        ),
        const Offset(0, -120),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      final privacySwitch = find.widgetWithText(
        SwitchListTile,
        'Toggle amounts',
      );
      await tester.ensureVisible(privacySwitch);
      await tester.pumpAndSettle();
      await tester.tap(privacySwitch);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(privacySwitch).value, isFalse);
      await tester.tap(privacySwitch);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(privacySwitch).value, isTrue);
      await tester.scrollUntilVisible(
        find.text('English'),
        -160,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('English').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('हिन्दी').last);
      await tester.pumpAndSettle();
      expect(find.text('भाषा'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
