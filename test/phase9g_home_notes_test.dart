import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/main.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

void main() {
  testWidgets(
    'saved note shows on Home and View all, edits and deletes consistently',
    (tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('UPI', 1000000, kind: 'UPI');
      await db.account('Cash', 0, kind: 'Cash');
      await db.setting('welcome_completed', 'true');
      final now = DateTime.now();
      await db.post(
        'income',
        100000,
        1,
        category: 14,
        note: 'Salary credit',
        date: now,
      );
      final expenseId = await db.post(
        'expense',
        25000,
        1,
        category: 1,
        note: 'Lunch',
        date: now,
      );
      await db.post(
        'transfer',
        20000,
        1,
        destination: 2,
        note: 'Cash withdrawal',
        date: now,
      );
      expect(await db.eligibleBalance(), 1075000);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [ledger.overrideWithValue(db)],
          child: const Paisaro(),
        ),
      );
      await tester.pumpAndSettle();

      // Combined balance is asserted against the ledger below; the hero
      // amount is RichText spans, while the UPI account row and Cash Flow
      // card expose plain text.
      expect(await db.eligibleBalance(), 1075000);
      expect(find.text('₹10,550.00'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('UPI · Lunch'),
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const PageStorageKey('home')),
              matching: find.byType(Scrollable),
            )
            .first,
        maxScrolls: 20,
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('UPI · Lunch'), findsOneWidget);
      expect(find.text('−₹250.00'), findsOneWidget);
      expect(find.text('Food & Dining'), findsWidgets);

      // View all list must show the same saved note in its own row.
      await tester.ensureVisible(find.text('View all'));
      await tester.tap(find.text('View all'));
      await tester.pumpAndSettle();
      expect(find.textContaining('UPI · Lunch'), findsOneWidget);
      expect(find.text('−₹250.00'), findsOneWidget);

      // Open the expense from View all and edit its note.
      await tester.tap(find.textContaining('UPI · Lunch'));
      await tester.pumpAndSettle();
      expect(find.text('Transaction details'), findsOneWidget);
      await tester.tap(find.text('Edit transaction'));
      await tester.pumpAndSettle();
      expect(find.byType(GlassComposer), findsOneWidget);
      await tester.tap(find.text('Note'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Office lunch');
      await tester.tap(find.text('Save note'));
      await tester.pumpAndSettle();
      final save = find.text('Save changes');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      // Return to Home without restarting the app.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.textContaining('UPI · Office lunch'), findsOneWidget);
      expect(find.textContaining('UPI · Lunch'), findsNothing);
      final edited = (await db.history()).firstWhere(
        (row) => row['id'] == expenseId,
      );
      expect(edited['note'], 'Office lunch');

      // Delete the expense; amounts revise immediately.
      await tester.tap(find.textContaining('UPI · Office lunch'));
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
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Office lunch'), findsNothing);
      expect(await db.eligibleBalance(), 1100000);
      expect(await db.history(), hasLength(2));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
    timeout: const Timeout(Duration(seconds: 90)),
  );
}
