import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/account_widgets.dart';
import 'package:paisaro/app/accounts.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/flows.dart';
import 'package:paisaro/app/lending.dart';
import 'package:paisaro/app/pin_panel.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/money.dart';
import 'package:paisaro/l10n/app_localizations.dart';
import 'package:paisaro/main.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

Widget host(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
  theme: Brand.theme(Brightness.light),
  locale: locale,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  home: child,
);

void main() {
  testWidgets(
    'account manager keeps the sheet and draft open when saving fails',
    (tester) async {
      var saves = 0;
      await tester.pumpWidget(
        host(
          Scaffold(
            body: AccountManager(
              row: const {
                'id': 1,
                'name': 'Everyday bank',
                'kind': 'Bank',
                'balance': 100000,
                'archived': 0,
                'included': 1,
                'preferred': 0,
                'icon': 0,
                'color': 0,
                'bank_id': null,
              },
              card: null,
              hasEntries: true,
              linkedBank: null,
              linkedCount: 0,
              hidden: false,
              money: rupees,
              accountType: (_) => 'Bank',
              onSave: (_, _, _, _, _, _) async {
                saves++;
                return 'That name is already used';
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(saves, 1);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(find.text('That name is already used'), findsOneWidget);
      expect(find.byType(AccountManager), findsOneWidget);
    },
  );

  testWidgets('settle in full locks the exact outstanding amount', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 1000000);
    await db.createIou('Asha', 500000, 1, true, DateTime.now());
    await tester.pumpWidget(host(LendingPage(db: db, money: rupees)));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AccountCell, 'Asha'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Record repayment'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settle in full'));
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(find.byType(TextField).last);
    expect(
      field.controller?.text,
      rupees(500000).replaceAll(RegExp('[₹,]'), ''),
    );
    await tester.tap(find.text('Record ${rupees(500000)}'));
    await tester.pumpAndSettle();
    expect(
      (await db.rows('SELECT remaining FROM iou_balances')).single['remaining'],
      0,
    );
  });

  testWidgets('an active transfer filter is shown as a segment, not as All', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Fixture bank', 100000);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [ledger.overrideWithValue(db)],
        child: const Paisaro(),
      ),
    );
    await tester.pumpAndSettle();
    final dynamic state = tester.state(find.byType(Book));
    state
      ..tab = 1
      ..filterKind = 'transfer';
    await state.load();
    await tester.pumpAndSettle();
    // The active filter is a filled glass chip, never a bare "All".
    final transferChip = tester.widget<GlassPanel>(
      find
          .ancestor(
            of: find.text('Transfer'),
            matching: find.byType(GlassPanel),
          )
          .first,
    );
    expect(transferChip.filled, isTrue);
    final allChip = tester.widget<GlassPanel>(
      find
          .ancestor(of: find.text('All'), matching: find.byType(GlassPanel))
          .first,
    );
    expect(allChip.filled, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('an overpaid card shows its credit instead of zero outstanding', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        Scaffold(
          body: CreditCardPage(
            account: const {
              'id': 1,
              'name': 'Everyday card',
              'kind': 'Credit',
              'balance': 50000,
              'archived': 0,
              'included': 0,
              'preferred': 0,
              'icon': 0,
              'color': 0,
              'bank_id': null,
              'holder': '',
              'last_four': '',
            },
            card: const {'credit_limit': 1000000, 'cycle': 1, 'due': 10},
            money: rupees,
            hidden: false,
            onEdit: () {},
            onStatement: () {},
            onPayments: () {},
            onPay: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Credit balance'), findsWidgets);
    expect(find.text('Outstanding'), findsNothing);
    expect(find.text('₹500.00'), findsWidgets);
  });

  testWidgets('one masked PIN field stays the same size for every PIN length', (
    tester,
  ) async {
    Size? initialSize;
    Future<void> expectField(int length) async {
      await tester.pumpWidget(
        host(
          Scaffold(
            body: PinPanel(
              value: '1' * length,
              onChanged: (_) {},
              onUnlock: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('pin-field'));
      expect(find.byType(TextField), findsOneWidget);
      expect(tester.widget<TextField>(field).obscureText, isTrue);
      expect(tester.widget<TextField>(field).controller!.text.length, length);
      final panel = find
          .ancestor(of: field, matching: find.byType(GlassPanel))
          .first;
      initialSize ??= tester.getSize(panel);
      expect(tester.getSize(panel), initialSize);
      expect(initialSize!.height, greaterThanOrEqualTo(72));
    }

    await expectField(0);
    await expectField(4);
    await expectField(5);
    await expectField(6);
  });

  testWidgets('archived chip reveals archived accounts on Accounts', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Open bank', 100000);
    await db.account('Old bank', 20000);
    await db.customStatement(
      "UPDATE accounts SET archived=1 WHERE name='Old bank'",
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [ledger.overrideWithValue(db)],
        child: const Paisaro(),
      ),
    );
    await tester.pumpAndSettle();
    final dynamic state = tester.state(find.byType(Book));
    state.tab = 2;
    await state.load();
    await tester.pumpAndSettle();
    expect(find.text('Archived'), findsWidgets);
    expect(find.textContaining('Old bank'), findsNothing);
    await tester.tap(find.widgetWithText(AccountCell, 'Archived'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Old bank'), findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
