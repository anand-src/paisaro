import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/profile.dart';
import 'package:paisaro/app/opening.dart';
import 'package:paisaro/app/welcome.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/main.dart';

/// DEV-01: a fresh install must reach a usable screen, and a genuinely failed
/// read must be distinguishable from an empty ledger.
void main() {
  Future<void> pump(WidgetTester tester, Ledger db) async {
    startupLedgerReady.value = false;
    startupResolvedSkin.value = null;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [ledger.overrideWithValue(db)],
        child: const Paisaro(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a fresh database reaches onboarding, not the load error', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await pump(tester, db);
    expect(find.text("Couldn't load your data"), findsNothing);
    // First launch is the welcome step; profile and first account follow.
    expect(find.byType(WelcomePage), findsOneWidget);
    final dynamic state = tester.state(find.byType(Book));
    expect(state.ready, isTrue);
    expect(state.loadFailed, isFalse);
    expect(state.welcomeNeeded, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a populated ledger opens Home with its balance and history', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Fixture bank', 100000);
    await db.post('expense', 25000, 1, category: 1, note: 'Fixture expense');
    await pump(tester, db);
    expect(find.text("Couldn't load your data"), findsNothing);
    // Phase 9G.1: the single-account row no longer repeats the hero total,
    // so the balance is asserted on the hero RichText itself.
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is RichText &&
            w.text.toPlainText().replaceAll(' ', '').contains('₹750.00'),
      ),
      findsWidgets,
    );
    // The recent feed uses the shared reference row; scroll it into view.
    await tester.scrollUntilVisible(
      find.text('−₹250.00'),
      300,
      scrollable: find
          .descendant(
            of: find.byKey(const PageStorageKey('home')),
            matching: find.byType(Scrollable),
          )
          .first,
      maxScrolls: 20,
    );
    await tester.pumpAndSettle();
    expect(find.text('−₹250.00'), findsOneWidget);
    expect(find.textContaining('Fixture expense'), findsOneWidget);
    final dynamic state = tester.state(find.byType(Book));
    expect(state.ready, isTrue);
    expect(state.loadFailed, isFalse);
    expect(state.welcomeNeeded, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a failed read shows load-specific copy, not the save error', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Fixture bank', 100000);
    // Categories are queried on startup; cards load lazily on Accounts.
    await db.customStatement('DROP TABLE categories');
    await pump(tester, db);
    expect(find.text("Couldn't load your data"), findsOneWidget);
    expect(
      find.text('Unable to save this change. Check the record and try again.'),
      findsNothing,
    );
    expect(find.text('Retry'), findsWidgets);
    final dynamic state = tester.state(find.byType(Book));
    expect(state.loadFailed, isTrue);
    expect(state.ready, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('onboarding offers a language switch that applies immediately', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await pump(tester, db);
    final start = find.text('Get Started');
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.translate_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.translate_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('हिन्दी'));
    await tester.pumpAndSettle();
    expect(
      Localizations.localeOf(tester.element(find.byType(ProfilePage)))
          .languageCode,
      'hi',
    );
    expect(
      (await db.rows("SELECT value FROM settings WHERE key='language'"))
          .single['value'],
      'hi',
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a ledger from a newer version asks for an update', (
    tester,
  ) async {
    // Real file I/O needs the real async zone inside a widget test.
    final file = (await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('paisaro-too-new-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/book.sqlite');
      final setup = Ledger(NativeDatabase(file));
      await setup.rows('SELECT 1');
      await setup.customStatement('PRAGMA user_version = 13');
      await setup.close();
      return file;
    }))!;
    final db = Ledger(NativeDatabase(file));
    addTearDown(db.close);
    await pump(tester, db);
    expect(find.text('Update Paisaro to open this ledger'), findsOneWidget);
    expect(find.text("Couldn't load your data"), findsNothing);
    final dynamic state = tester.state(find.byType(Book));
    expect(state.schemaTooNew, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
