import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/account_widgets.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/l10n/app_localizations.dart';
import 'package:paisaro/main.dart';

import 'search_update_test.dart' as discovery;

class DelayedLedger extends Ledger {
  DelayedLedger() : super(NativeDatabase.memory());
  bool hold = false;
  final requests = <Completer<List<Map<String, dynamic>>>>[];
  final scopes = <Map<String, Object?>>[];

  @override
  Future<List<Map<String, dynamic>>> history({
    String query = '',
    String? kind,
    int? account,
    int? category,
    int? label,
    DateTime? start,
    DateTime? end,
    int? minimum,
    int? maximum,
    int? limit = 30,
    int offset = 0,
  }) {
    if (hold && (limit == 30 || limit == 10)) {
      scopes.add({
        'query': query,
        'kind': kind,
        'account': account,
        'category': category,
        'label': label,
        'start': start,
        'end': end,
      });
      final request = Completer<List<Map<String, dynamic>>>();
      requests.add(request);
      return request.future;
    }
    return super.history(
      query: query,
      kind: kind,
      account: account,
      category: category,
      label: label,
      start: start,
      end: end,
      minimum: minimum,
      maximum: maximum,
      limit: limit,
      offset: offset,
    );
  }
}

Future<DelayedLedger> mountBook(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final db = DelayedLedger();
  addTearDown(db.close);
  await discovery.seed(db);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [ledger.overrideWithValue(db)],
      child: const Paisaro(),
    ),
  );
  await tester.pumpAndSettle();
  return db;
}

void main() {
  test('enabled input edges contrast with actual theme fill, not decorative borders', () {
    double ratio(Color a, Color b) {
      final x = a.computeLuminance(), y = b.computeLuminance();
      return x > y ? (x + .05) / (y + .05) : (y + .05) / (x + .05);
    }

    for (final brightness in Brightness.values) {
      final theme = Brand.theme(brightness);
      final input = theme.inputDecorationTheme;
      for (final border in [input.border!, input.enabledBorder!]) {
        expect(
          ratio(border.borderSide.color, input.fillColor!),
          greaterThanOrEqualTo(3),
        );
      }
      expect(
        input.enabledBorder!.borderSide.color,
        isNot(brightness == Brightness.dark ? Brand.darkBorder : Brand.border),
      );
    }
  });

  testWidgets(
    'Home View all clears every scope and hides old rows before loading',
    (tester) async {
      final db = await mountBook(tester);
      final dynamic state = tester.state(find.byType(Book));
      state.tab = 1;
      state.filterAccount = 1;
      state.filterCategory = 1;
      state.filterLabel = 1;
      state.filterKind = 'expense';
      state.range = DateTimeRange(start: DateTime(2020), end: DateTime(2021));
      state.onSearch('coffee');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      db.hold = true;
      final viewAll = find.widgetWithText(TextButton, 'View all').first;
      await tester.scrollUntilVisible(
        viewAll,
        300,
        scrollable: find
            .descendant(
              of: find.byKey(const PageStorageKey('home')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(viewAll);
      await tester.pump();
      expect(state.tab, 1);
      expect(db.scopes.last.values.where((v) => v != null && v != ''), isEmpty);
      expect(
        find.byKey(const ValueKey('transactions-pending')),
        findsOneWidget,
      );
      expect(find.byType(AccountCell).hitTestable(), findsNothing);
      db.requests.last.complete(await db.history(limit: 99));
      await tester.pumpAndSettle();
      expect(state.events.length, 4);
      expect(state.filtersActive, isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'history ignores old successes, debounce races, errors and global refresh writes',
    (tester) async {
      final db = await mountBook(tester);
      final all = await db.history(limit: 99);
      final dynamic state = tester.state(find.byType(Book));
      state.tab = 1;
      db.hold = true;
      state.onSearch('old');
      await tester.pump(const Duration(milliseconds: 300));
      final refresh = state.refresh() as Future<void>;
      await tester.pump();
      state.onSearch('new');
      // An older response during the debounce window must not become current.
      db.requests[0].complete(all);
      await tester.pump(const Duration(milliseconds: 300));
      expect(state.transactionsLoading, isTrue);
      db.requests.last.complete([all.first]);
      await tester.pumpAndSettle();
      expect(state.events.length, 1);
      db.requests[1].complete(all);
      await refresh;
      await tester.pumpAndSettle();
      expect(state.events.length, 1);
      state.onSearch('failure');
      await tester.pump(const Duration(milliseconds: 300));
      db.requests.last.completeError(StateError('offline read failure'));
      await tester.pumpAndSettle();
      expect(find.text('Retry').hitTestable(), findsOneWidget);
      expect(find.byType(AccountCell).hitTestable(), findsNothing);
      await tester.tap(find.text('Retry'));
      await tester.pump();
      db.requests.last.complete(all);
      await tester.pumpAndSettle();
      expect(state.events.length, 4);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Search reserves overview and row geometry through debounce, failure and retry',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = DelayedLedger();
      addTearDown(db.close);
      await discovery.seed(db);
      await tester.pumpWidget(discovery.host(discovery.page(db)));
      await tester.pumpAndSettle();
      final before = tester.getSize(find.byType(AccountCell).first);
      final future = find.byType(
        FutureBuilder<(List<Map<String, dynamic>>, List<Map<String, dynamic>>)>,
      );
      final height = tester.getSize(future).height;
      db.hold = true;
      await tester.enterText(
        find.byKey(const ValueKey('discovery-search')),
        'coffee',
      );
      await tester.pump();
      expect(tester.getSize(future).height, height);
      expect(tester.getSize(find.byType(AccountCell).first), before);
      expect(find.byType(AccountCell).hitTestable(), findsNothing);
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.getSize(future).height, height);
      db.requests.last.completeError(StateError('read failed'));
      await tester.pumpAndSettle();
      expect(tester.getSize(future).height, height);
      expect(find.text('Retry').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pump();
      db.requests.last.complete(await db.history(limit: 99));
      await tester.pumpAndSettle();
      expect(find.byType(AsyncContentPlaceholder), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'card balance keeps 2x text scaling without a scaleDown ancestor',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: Brand.theme(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 900),
              textScaler: TextScaler.linear(2),
            ),
            child: Builder(
              builder: (context) => Scaffold(
                body: SizedBox(
                  width: 280,
                  height: AccountCardView.heightFor(context, width: 280),
                  child: const AccountCardView(
                    name: 'Checking',
                    typeLabel: 'Bank',
                    balance: '₹12,34,56,78,901.23',
                    icon: 0,
                    color: 0,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final money = find.byType(MoneyText);
      expect(
        find.ancestor(of: money, matching: find.byType(FittedBox)),
        findsNothing,
      );
      final text = tester.widget<Text>(find.text('₹12,34,56,78,901.23'));
      expect(text.maxLines, isNull);
      expect(tester.takeException(), isNull);
    },
  );
}
