import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/main.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/app/transaction_row.dart';

void main() {
  testWidgets(
    'Home excludes archived accounts; all new destinations and quick transaction filters work',
    (tester) async {
      tester.view.physicalSize = const Size(390, 950);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Bank', 1000000);
      await db.account('Cash', 10000, kind: 'Cash');
      await db.account('Excluded', 50000, included: false);
      await db.account('Archived', 20000);
      await db.updateAccount(
        4,
        'Archived',
        archived: true,
        included: true,
        preferred: false,
      );
      await db.account('Credit', 2000, kind: 'Credit', creditLimit: 500000);
      await db.post('income', 1000, 1, category: 14);
      await db.post('expense', 100, 1, category: 1);
      await db.post('transfer', 500, 1, destination: 2);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [ledger.overrideWithValue(db)],
          child: const Paisaro(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('₹ 10,109.00'), findsOneWidget);
      expect(find.text('Net cash flow'), findsNothing);
      await tester.tap(find.text('Accounts').last);
      await tester.pumpAndSettle();
      expect(find.byType(PageView), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('account-page-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Manage account').first);
      await tester.pumpAndSettle();
      final edit = find.text('Edit account details');
      await tester.ensureVisible(edit);
      await tester.tap(edit);
      await tester.pumpAndSettle();
      final holder = find.byKey(const ValueKey('account-holder'));
      await tester.ensureVisible(holder);
      await tester.enterText(holder, 'Native ledger holder');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Account'));
      await tester.pumpAndSettle();
      expect(
        (await db.rows('SELECT holder FROM accounts WHERE id=1'))
            .single['holder'],
        'Native ledger holder',
      );
      await tester.tap(find.text('Reports').last);
      await tester.pumpAndSettle();
      expect(find.text('Monthly'), findsWidgets);
      await tester.tap(find.text('Search').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('View all').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Income').first);
      await tester.pumpAndSettle();
      expect(find.byType(TransactionRow), findsOneWidget);
      expect(find.text('Salary'), findsOneWidget);
      await tester.tap(find.text('Expense').first);
      await tester.pumpAndSettle();
      expect(find.byType(TransactionRow), findsOneWidget);
      expect(find.text('Food & Dining'), findsOneWidget);
      await tester.tap(find.text('All').first);
      await tester.pumpAndSettle();
      expect(find.byType(TransactionRow), findsNWidgets(3));
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Home').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('More').first);
      await tester.pumpAndSettle();
      expect(find.text('Budgets'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}
