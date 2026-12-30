import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/lending.dart';
import 'package:paisaro/app/reports.dart';
import 'package:paisaro/app/transaction_row.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/money.dart';
import 'package:paisaro/l10n/app_localizations.dart';
import 'package:paisaro/main.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

/// Phase 9G.1: small-screen truncations (G-06) and the single-account
/// balance duplication on Home (G-07). Written failing-first.
void main() {
  group('Home balance presentation', () {
    Future<void> pumpHome(WidgetTester tester, Ledger db) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [ledger.overrideWithValue(db)],
          child: const Paisaro(),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('single account: name shown, amount not repeated', (
      tester,
    ) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('UPI', 1000000, kind: 'UPI');
      await db.setting('welcome_completed', 'true');
      await pumpHome(tester, db);
      // Account identity is available on Home.
      expect(find.text('UPI'), findsWidgets);
      // The hero total is RichText; a plain-text repeat of the same amount
      // in the account row is the duplication being removed.
      expect(find.text('₹10,000.00'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('multiple accounts: selected balance stays visible', (
      tester,
    ) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('UPI', 1000000, kind: 'UPI');
      await db.account('Cash', 20000, kind: 'Cash');
      await db.setting('welcome_completed', 'true');
      await pumpHome(tester, db);
      // UPI (preferred/first) balance differs from the ₹10,200 combined
      // hero, so the row amount is useful context and must remain.
      expect(find.text('₹10,000.00'), findsOneWidget);
      expect(find.text('UPI'), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('small-screen wrapping', () {
    testWidgets('transaction row wraps name/subtitle instead of truncating', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final row = <String, dynamic>{
        'kind': 'expense',
        'title': 'Food & Dining',
        'note': 'Lunch',
        'account': 'UPI',
        'target': null,
        'account_icon': 0,
        'category_artwork': null,
        'category_symbol': null,
        'category_tint': null,
        'category_color': 0,
        'category_icon': 0,
        'stamp': DateTime.now().millisecondsSinceEpoch,
        'amount': 25000,
        'label_names': '',
      };
      await tester.pumpWidget(
        MaterialApp(
          theme: Brand.theme(Brightness.light, skin: GlassSkin.ruby),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 700),
              textScaler: TextScaler.linear(1.3),
            ),
            child: Scaffold(
              body: GlassScope(
                skin: GlassSkin.ruby,
                brightness: Brightness.light,
                child: SizedBox(
                  width: 320,
                  child: TransactionRow(
                    row: row,
                    hidden: false,
                    preferCategory: true,
                    categoryName: (v) => v,
                    eventType: (v) => v,
                    onTap: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final name = tester.widget<Text>(find.text('Food & Dining'));
      expect(name.maxLines, isNot(1), reason: 'name may wrap to two lines');
      final subtitle = tester.widget<Text>(find.textContaining('UPI · Lunch'));
      expect(
        subtitle.maxLines,
        isNot(1),
        reason: 'subtitle may wrap to two lines',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('lending filters wrap at 320dp with enlarged text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('UPI', 1000000, kind: 'UPI');
      await tester.pumpWidget(
        MaterialApp(
          theme: Brand.theme(Brightness.light, skin: GlassSkin.ruby),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: GlassScope(
              skin: GlassSkin.ruby,
              brightness: Brightness.light,
              child: LendingPage(db: db, money: rupees),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final borrowed = tester.widget<Text>(find.text('Money borrowed'));
      expect(
        borrowed.maxLines,
        isNot(1),
        reason: 'Money borrowed may wrap instead of truncating',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('reports Hindi month bucket is wide enough at 320dp', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Fixture', 0);
      final now = DateTime.now();
      for (var day = 1; day <= 28; day++) {
        await db.post(
          'expense',
          50000,
          1,
          category: 1,
          date: DateTime(now.year, now.month, day),
        );
      }
      final accounts = await db.rows('SELECT * FROM accounts');
      await tester.pumpWidget(
        MaterialApp(
          theme: Brand.theme(Brightness.light),
          locale: const Locale('hi'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Reports(
            db: db,
            accounts: accounts,
            money: rupees,
            category: (name) => name,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('दैनिक'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('दैनिक'));
      await tester.pumpAndSettle();
      final chart = find.byKey(const ValueKey('report-bar'));
      expect(chart, findsOneWidget);
      await tester.ensureVisible(chart);
      await tester.pumpAndSettle();
      final label = find
          .descendant(of: chart, matching: find.byType(Text))
          .first;
      final column = find
          .ancestor(of: label, matching: find.byType(Column))
          .first;
      final bucket = tester.getSize(column).width;
      expect(
        bucket,
        greaterThanOrEqualTo(44),
        reason: 'Hindi month label needs a wider bucket than 34dp',
      );
      expect(tester.takeException(), isNull);
    });
  });
}
