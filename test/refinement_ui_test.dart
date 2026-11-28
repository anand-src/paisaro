import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/accounts_carousel.dart';
import 'package:paisaro/app/navigation.dart';
import 'package:paisaro/app/transaction_row.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/main.dart';

void main() {
  testWidgets(
    'accounts have no type tabs, chart cards and explicitly shared linked balances',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Everyday', 1000000);
      await db.account('Linked debit', 0, kind: 'Debit', bankId: 1);
      await db.account('Pocket', 10000, kind: 'Cash');
      await db.account('Credit', 5000, kind: 'Credit', creditLimit: 500000);
      await db.post('expense', 100, 3, category: 1, note: 'Cash only');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [ledger.overrideWithValue(db)],
          child: const Paisaro(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accounts').last);
      await tester.pumpAndSettle();
      expect(find.byType(FilterChip), findsNothing);
      expect(
        tester.getRect(find.byKey(const PageStorageKey('accounts'))).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(GlassNavigation)).top),
      );
      expect(find.text('Works fully offline'), findsNothing);
      expect(find.text('Holder not added'), findsNothing);
      expect(find.text('No number added'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('account-page-2')));
      await tester.pumpAndSettle();
      expect(find.text('Shared bank balance'), findsOneWidget);
      final card = tester.getSize(find.byType(AccountCarouselCard).first);
      expect(card.height, lessThanOrEqualTo(card.width / 1.8 + 15));
      final cash = find.byKey(const ValueKey('account-page-3'));
      await tester.ensureVisible(cash);
      await tester.tap(cash);
      await tester.pumpAndSettle();
      final title = find.text('Cash only');
      await tester.scrollUntilVisible(
        title,
        160,
        scrollable: find
            .descendant(
              of: find.byKey(const PageStorageKey('accounts')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(title, findsOneWidget);
      expect(find.byType(TransactionRow), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets('Android low-RAM capability uses opaque navigation', (
    tester,
  ) async {
    const channel = MethodChannel('app.paisaro/device');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => true,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 10000);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [ledger.overrideWithValue(db)],
        child: const Paisaro(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
