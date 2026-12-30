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
      await tester.tap(find.text('Accounts').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('account-page-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('account-card-1')));
      await tester.pumpAndSettle();
      expect(find.text('+\u20b97.00'), findsOneWidget);
      await tester.tap(find.text('Account history'));
      await tester.pumpAndSettle();
      final incomingTransfer = tester.widgetList<TransactionRow>(find.byType(TransactionRow)).singleWhere((tile) => tile.amountOverride == '+\u20b97.00');
      expect(incomingTransfer.row['kind'], 'transfer');
      await tester.tap(find.byTooltip('Back').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('account-page-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('account-card-2')));
      await tester.pumpAndSettle();
      expect(find.text('My UPI'), findsWidgets);
      expect(find.text('\u20b9500.00'), findsOneWidget);
      expect(find.text('\u20b9100.00'), findsOneWidget);
      expect(find.text('Net cash flow'), findsNothing);
      expect((await db.history(account: 2)).length, 4);
      expect((await db.history(account: 3)).length, 2);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}
