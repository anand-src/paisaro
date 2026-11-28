import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/main.dart';
import 'package:paisaro/app/transaction_row.dart';

void main() {
  testWidgets(
    'linked UPI history and monthly totals use signed parent-bank entries',
    (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Bank', 1000000);
      await db.account('My UPI', 0, kind: 'UPI', bankId: 1);
      await db.account('Cash', 20000, kind: 'Cash');
      await db.post('income', 50000, 2, category: 14);
      await db.post('expense', 10000, 2, category: 1);
      await db.post('transfer', 2500, 2, destination: 3);
      await db.post('transfer', 700, 3, destination: 2);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [ledger.overrideWithValue(db)],
          child: const Paisaro(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accounts'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('account-page-1')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('+₹7.00'),
        150,
        scrollable: find
            .descendant(
              of: find.byKey(const PageStorageKey('accounts')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('+₹7.00'), findsOneWidget);
      final incomingTransfer = tester
          .widgetList<TransactionRow>(find.byType(TransactionRow))
          .singleWhere((tile) => tile.amountOverride == '+₹7.00');
      expect(incomingTransfer.row['kind'], 'transfer');
      await tester.drag(
        find.byKey(const PageStorageKey('accounts')),
        const Offset(0, 600),
      );
      await tester.pumpAndSettle();
      final upiChip = find.byKey(const ValueKey('account-page-2'));
      await tester.ensureVisible(upiChip);
      await tester.tap(upiChip);
      await tester.pumpAndSettle();
      expect(find.text('My UPI'), findsWidgets);
      expect(find.text('₹500.00'), findsOneWidget);
      expect(find.text('₹100.00'), findsOneWidget);
      expect(find.text('Net cash flow'), findsNothing);
      expect((await db.history(account: 2)).length, 4);
      expect((await db.history(account: 3)).length, 2);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}
