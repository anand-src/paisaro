import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/account_widgets.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/finance_insights.dart';
import 'package:paisaro/main.dart';

Future<Ledger> mount(
  WidgetTester tester, {
  int count = 2,
  bool dark = false,
  double scale = 1,
  bool longNegative = false,
}) async {
  tester.view.physicalSize = const Size(320, 850);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final db = Ledger(NativeDatabase.memory());
  addTearDown(db.close);
  await db.setting('welcome_completed', 'true');
  await db.setting('theme', dark ? 'dark' : 'light');
  for (var i = 0; i < count; i++) {
    await db.account(
      i == 0
          ? longNegative
                ? 'A very long bank account name that must never collide with money'
                : 'Bank Account'
          : i == 1
          ? 'Cash'
          : 'Account $i',
      i < 2 ? 100000 : 0,
      kind: i == 1 ? 'Cash' : 'Bank',
      holder: i == 0 ? 'Local holder' : '',
      lastFour: i == 0 ? '1234' : '',
    );
  }
  if (count > 0) {
    await db.post(
      'expense',
      longNegative ? 98765432100 : 12500,
      1,
      category: 1,
      note: 'Bank expense',
    );
  }
  if (count > 1) {
    await db.post('income', 5000, 2, category: 14, note: 'Cash income');
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [ledger.overrideWithValue(db)],
      child: const Paisaro(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Accounts').last);
  await tester.pumpAndSettle();
  return db;
}

void main() {
  for (final count in [0, 1, 12]) {
    testWidgets(
      '$count accounts show only real account cards without overflowing dots',
      (tester) async {
        final db = await mount(tester, count: count);
        final dynamic state = tester.state(find.byType(Book));
        if (count == 0) {
          expect(find.byType(PageView), findsNothing);
          expect(state.selectedAccount, isNull);
        } else {
          final pages = tester.widget<PageView>(find.byType(PageView));
          expect(pages.childrenDelegate.estimatedChildCount, count);
          expect(state.selectedAccount['id'], 1);
        }
        expect(find.byKey(const ValueKey('account-card-all')), findsNothing);
        expect(
          (await db.rows('SELECT COUNT(*) n FROM accounts')).single['n'],
          count,
        );
        expect(tester.takeException(), isNull);
        if (count == 12) {
          state.selectAccount(11);
          await tester.pumpAndSettle();
          expect(state.selectedAccount['name'], 'Account 11');
          expect(find.byKey(const ValueKey('account-page-12')), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets(
    'slow and cancelled drag, fling, indicator and vertical card gesture use native paging',
    (tester) async {
      await mount(tester);
      final dynamic state = tester.state(find.byType(Book));
      final view = find.byKey(const ValueKey('accounts-carousel'));
      final origin = tester.getCenter(view);
      final gesture = await tester.startGesture(origin);
      await gesture.moveBy(const Offset(-20, 0));
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveBy(const Offset(-55, 0));
      await tester.pump(const Duration(milliseconds: 250));
      final bank = tester.getRect(find.byKey(const ValueKey('account-card-1')));
      final cash = tester.getRect(find.byKey(const ValueKey('account-card-2')));
      expect(bank.left, lessThan(0));
      expect(cash.left, lessThan(320));
      expect(state.selectedAccount['id'], 1);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(state.accountPage, 0);
      expect(state.accountEvents.single['note'], 'Bank expense');

      final drag = await tester.startGesture(origin);
      for (var i = 0; i < 5; i++) {
        await drag.moveBy(const Offset(-38, 0));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(
        state.selectedAccount['id'],
        2,
        reason: 'Selection follows the page crossing the midpoint',
      );
      await drag.up();
      await tester.pumpAndSettle();
      expect(state.selectedAccount['id'], 2);
      expect(state.accIn, 5000);
      expect(state.accountEvents.single['note'], 'Cash income');
      await tester.tap(find.byKey(const ValueKey('account-page-1')));
      await tester.pumpAndSettle();
      expect(state.selectedAccount['id'], 1);
      expect(state.balancePoints.last.paise, 87500);
      expect(state.accIn, 0);
      expect(state.accOut, 12500);
      tester.view.physicalSize = const Size(320, 330);
      await tester.pumpAndSettle();
      final before = tester.getTopLeft(view).dy;
      await tester.drag(view, const Offset(0, -180));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(view).dy, lessThan(before));
      expect(state.accountPage, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'stable ID survives reorder; deletion selects an existing account; View all matches selection',
    (tester) async {
      final db = await mount(tester, count: 3);
      final dynamic state = tester.state(find.byType(Book));
      await tester.tap(find.byKey(const ValueKey('account-page-2')));
      await tester.pumpAndSettle();
      await db.updateAccount(
        2,
        'Cash renamed',
        archived: false,
        included: true,
        preferred: true,
      );
      await state.load();
      await tester.pumpAndSettle();
      expect(state.selectedAccount['id'], 2);
      expect(state.accountPage, 0);
      expect(state.pages.page, 0);
      await tester.tap(find.byKey(const ValueKey('account-card-2')));
      await tester.pumpAndSettle();
      final viewAll = find.text('View all').last;
      await tester.ensureVisible(viewAll);
      await tester.tap(viewAll);
      await tester.pumpAndSettle();
      expect(state.filterAccount, 2);
      expect(state.events.single['note'], 'Cash income');
      await tester.tap(find.byTooltip('Back').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('account-page-3')));
      await tester.pumpAndSettle();
      await db.deleteAccount(3);
      await state.load();
      await tester.pumpAndSettle();
      expect(state.selectedAccount['id'], 2);
      expect(state.accountPage, 0);
      expect(state.pages.page, 0);
      await tester.tap(find.byKey(const ValueKey('account-card-2')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('View all').last);
      await tester.tap(find.text('View all').last);
      await tester.pumpAndSettle();
      expect(state.filterAccount, 2);
      expect(state.events.single['note'], 'Cash income');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final dark in [false, true]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        '320px long name and large negative INR dark=$dark scale=$scale stays single-line and masks',
        (tester) async {
          await mount(tester, dark: dark, scale: scale, longNegative: true);
          await tester.tap(find.byKey(const ValueKey('account-page-1')));
          await tester.pumpAndSettle();
          final card = tester.widget<AccountGlassTile>(
            find.byKey(const ValueKey('account-card-1')),
          );
          expect(card.balance, '−₹98,76,53,321.00');
          final money = find.descendant(
            of: find.byKey(const ValueKey('account-card-1')),
            matching: find.text('−₹98,76,53,321.00'),
          );
          // The long amount is scaled down by FittedBox, so the painted box
          // (not the Text's intrinsic size) must fit the card.
          final moneyBox = find
              .ancestor(of: money, matching: find.byType(FittedBox))
              .first;
          expect(tester.getSize(moneyBox).width, lessThanOrEqualTo(320));
          final dynamic state = tester.state(find.byType(Book));
          await state.pref('hidden', 'true');
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<AccountGlassTile>(
                  find.byKey(const ValueKey('account-card-1')),
                )
                .balance,
            '••••',
          );
          expect(find.textContaining('98,76,53'), findsNothing);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    }
  }

  test('overview chart shares eligible balance scope and saved colours remain unchanged', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 100000);
    await db.account('Cash', 20000, kind: 'Cash');
    await db.account('Custom green bank', 0, color: 0);
    await db.account('Excluded', 50000, included: false);
    await db.account('Linked', 0, kind: 'UPI', bankId: 1);
    await db.post('transfer', 1000, 1, destination: 2);
    await db.post('expense', 500, 5, category: 1);
    final rows = await db.rows('SELECT * FROM accounts ORDER BY id');
    expect(rows[0]['color'], 1);
    expect(rows[1]['color'], 0);
    expect(rows[2]['color'], 0);
    expect(
      (await db.allAccountsBalanceHistory(DateTime.now())).last.paise,
      119500,
    );
    expect(await db.eligibleBalance(), 119500);
    expect(db.schemaVersion, 12);
  });
}
