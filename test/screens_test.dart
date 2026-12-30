import 'package:paisaro_glass/paisaro_glass.dart';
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

      await tester.ensureVisible(find.text('Get Started'));
      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Ananya');
      await tester.pump();
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Everyday');
      await tester.enterText(find.byType(TextField).last, '1000.25');
      await tester.tap(find.text('Create first account').last);
      await tester.pumpAndSettle();
      expect(await db.eligibleBalance(), 100025);
      // ---- balance privacy toggle ----
      // Phase 9G.1: single-account Home shows the total in the hero only;
      // assert it on the hero RichText (hidden mode renders bullets).
      Finder heroAmount(String value) => find.byWidgetPredicate(
        (w) =>
            w is RichText &&
            w.text.toPlainText().replaceAll(' ', '').contains(value),
      );
      await tester.tap(find.byTooltip('Hide amounts'));
      await tester.pumpAndSettle();
      expect(heroAmount('₹1,000.25'), findsNothing);
      await tester.tap(find.byTooltip('Show amounts'));
      await tester.pumpAndSettle();
      expect(heroAmount('₹1,000.25'), findsOneWidget);

      // ---- record an expense through the bottom-sheet flow ----
      await tester.tap(find.byTooltip('Add transaction'));
      await tester.pumpAndSettle();
      expect(find.text('Add transaction'), findsWidgets);
      await tester.enterText(find.byType(TextField).first, '125');
      final categoryChip = find.text('Food & Dining').first;
      await tester.ensureVisible(categoryChip);
      await tester.tap(categoryChip);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save expense'));
      await tester.pumpAndSettle();
      expect(heroAmount('₹875.25'), findsOneWidget);
      expect(await db.eligibleBalance(), 87525);
      await tester.tap(find.text('View transaction'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is GlassTap && w.label == 'Transaction actions',
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Delete transaction'));
      await tester.tap(find.text('Delete transaction'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await db.eligibleBalance(), 87525);
      if (find.text('Transaction details').evaluate().isEmpty) {
        // Phase 9G.1 wrapped rows can sit below the fold; scroll the row
        // into view before tapping it (same flow, same assertions).
        await tester.ensureVisible(find.textContaining('125.00').last);
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('125.00').last);
        await tester.pumpAndSettle();
      }
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is GlassTap && w.label == 'Transaction actions',
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Delete transaction'));
      await tester.tap(find.text('Delete transaction'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(heroAmount('₹1,000.25'), findsOneWidget);
      expect(find.byType(TransactionRow), findsNothing);

      // ---- primary tabs and account-specific history ----
      await tester.tap(find.text('Accounts'));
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
      await tester.tap(find.text('More'));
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
      // Balance privacy now lives on its own page, opened from Settings.
      await tester.scrollUntilVisible(
        find.text('Show amounts'),
        160,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show amounts'));
      await tester.pumpAndSettle();
      final privacySwitch = find.byType(Switch);
      expect(tester.widget<Switch>(privacySwitch).value, isTrue);
      await tester.tap(privacySwitch);
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(privacySwitch).value, isFalse);
      await tester.tap(privacySwitch);
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(privacySwitch).value, isTrue);
      await tester.tap(
        find.byWidgetPredicate((w) => w is GlassTap && w.label == 'Back'),
      );
      await tester.pumpAndSettle();

      // Language is chosen on its own page and saved explicitly.
      await tester.scrollUntilVisible(
        find.text('Language'),
        -160,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Language'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('हिन्दी').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save language'));
      await tester.pumpAndSettle();
      expect(find.text('भाषा'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
