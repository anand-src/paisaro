import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/account_widgets.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/flows.dart';
import 'package:paisaro/app/search_discovery.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/l10n/app_localizations.dart';
import 'package:paisaro/main.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

Future<Ledger> pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 950);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final db = Ledger(NativeDatabase.memory());
  addTearDown(db.close);
  await db.account('Bank', 1000000);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [ledger.overrideWithValue(db)],
      child: const Paisaro(),
    ),
  );
  await tester.pumpAndSettle();
  return db;
}

int navigationIndex(WidgetTester tester) =>
    tester.widget<GlassNav>(find.byType(GlassNav)).index ?? -1;

void main() {
  testWidgets('More tab does not highlight Home', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('More').first);
    await tester.pumpAndSettle();
    expect(navigationIndex(tester), -1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('account card actions keep a 48dp touch target', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Accounts').last);
    await tester.pumpAndSettle();
    final button = find
        .ancestor(
          of: find.byTooltip('Manage account').first,
          matching: find.byType(IconButton),
        )
        .first;
    final size = tester.getSize(button);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets('Transactions back arrow returns to where the user came from', (
    tester,
  ) async {
    await pumpApp(tester);

    // From Home.
    await tester.tap(find.widgetWithText(TextButton, 'View all').first);
    await tester.pumpAndSettle();
    // The Transactions tab replaces the nav bar with the Add action.
    expect(find.text('Add transaction'), findsWidgets);
    expect(find.byType(GlassNav), findsNothing);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(navigationIndex(tester), 0);

    // From Accounts: open the account, then its history.
    await tester.tap(find.text('Accounts').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('account-card-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AccountActionOrb, 'Account history'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(navigationIndex(tester), 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an invalid stored language falls back safely', (tester) async {
    tester.view.physicalSize = const Size(390, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 100000);
    await db.setting('language', 'fr');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [ledger.overrideWithValue(db)],
        child: const Paisaro(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Language'), 120);
    expect(find.text('Language'), findsWidgets);
  });

  testWidgets('a damaged profile photo does not block the profile form', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.setting('profile_name', 'Test User');
    await db.setting('profile_photo', 'not-base64');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [ledger.overrideWithValue(db)],
        child: const Paisaro(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Test User').first);
    await tester.tap(find.widgetWithText(ListTile, 'Test User').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit profile').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final field = tester.widget<TextFormField>(find.byType(TextFormField).first);
    expect(field.controller?.text, 'Test User');
  });

  testWidgets('filters ignore a category that no longer exists', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: Brand.theme(Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: FiltersSheet(
            query: '',
            kind: null,
            account: null,
            category: 999,
            label: null,
            range: null,
            accounts: const [],
            categories: const [],
            labels: const [],
            categoryName: (value) => value,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('applying filters keeps the selected Search period', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Search').last);
    await tester.pumpAndSettle();
    // Pick a non-default period from the period menu.
    await tester.tap(find.byType(PopupMenuButton<DiscoveryPeriod>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Previous month').last);
    await tester.pumpAndSettle();
    expect(find.text('Previous month'), findsOneWidget);
    // Opening filters from another chip and applying must not reset it.
    await tester.tap(find.text('All').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply Filters'));
    await tester.pumpAndSettle();
    expect(find.text('Previous month'), findsOneWidget);
  });

  test('credit card terms can be corrected', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Card', 0, kind: 'Credit', creditLimit: 100000, cycle: 5, due: 10);
    await db.updateAccount(
      1,
      'Card',
      archived: false,
      included: false,
      preferred: false,
      creditLimit: 200000,
      cycle: 15,
      due: 20,
    );
    final card = (await db.rows('SELECT * FROM cards WHERE account=1')).single;
    expect(card['credit_limit'], 200000);
    expect(card['cycle'], 15);
    expect(card['due'], 20);
    await expectLater(
      db.updateAccount(
        1,
        'Card',
        archived: false,
        included: false,
        preferred: false,
        creditLimit: 0,
        cycle: 1,
        due: 1,
      ),
      throwsFormatException,
    );
    await db.account('Bank', 0);
    await expectLater(
      db.updateAccount(
        2,
        'Bank',
        archived: false,
        included: true,
        preferred: false,
        creditLimit: 1000,
        cycle: 1,
        due: 1,
      ),
      throwsFormatException,
    );
  });
}
