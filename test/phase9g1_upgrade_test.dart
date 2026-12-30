import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/opening.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/main.dart';

/// Phase 9G.1 P0: an existing ledger must never be treated as a first run
/// just because the onboarding preference is missing or stale.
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

  Future<dynamic> bookState(WidgetTester tester) async {
    final state = tester.state(find.byType(Book));
    await tester.pumpWidget(const SizedBox.shrink());
    return state;
  }

  testWidgets('populated ledger with welcome_completed=false opens Home', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Fixture bank', 100000);
    await db.post('expense', 25000, 1, category: 1, note: 'Fixture');
    await db.setting('welcome_completed', 'false');
    await pump(tester, db);
    expect(find.text("Couldn't load your data"), findsNothing);
    expect(find.text('Get Started'), findsNothing);
    final state = await bookState(tester);
    expect(state.welcomeNeeded, isFalse);
    expect(state.loadFailed, isFalse);
    // The stale preference is repaired in place; data is untouched.
    final rows = await db.rows(
      "SELECT value FROM settings WHERE key='welcome_completed'",
    );
    expect(rows.single['value'], 'true');
    expect(await db.eligibleBalance(), 75000);
  });

  testWidgets('populated ledger with no onboarding pref opens Home', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Fixture bank', 100000);
    await db.setting('profile_name', 'QA User');
    await pump(tester, db);
    expect(find.text('Get Started'), findsNothing);
    final state = await bookState(tester);
    expect(state.welcomeNeeded, isFalse);
    expect(state.loadFailed, isFalse);
    expect(await db.eligibleBalance(), 100000);
  });

  testWidgets('empty ledger still reaches onboarding', (tester) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await pump(tester, db);
    final state = await bookState(tester);
    expect(state.welcomeNeeded, isTrue);
    expect(state.loadFailed, isFalse);
  });

  test('file ledger reopen preserves balances, rows and preferences', () async {
    final dir = await Directory.systemTemp.createTemp('paisaro-9g1-reopen-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/paisaro.sqlite');

    Future<int> seedAndMeasure() async {
      final db = Ledger(NativeDatabase(file));
      await db.rows('SELECT 1');
      await db.account('QA Bank', 500000, kind: 'Bank');
      await db.account('QA Cash', 0, kind: 'Cash');
      await db.post(
        'income',
        100000,
        1,
        category: 14,
        note: 'QA salary',
        date: DateTime(2026, 12, 1),
      );
      await db.post(
        'expense',
        25000,
        1,
        category: 1,
        note: 'QA lunch',
        date: DateTime(2026, 12, 2),
      );
      await db.post(
        'transfer',
        20000,
        1,
        destination: 2,
        note: 'QA move',
        date: DateTime(2026, 12, 3),
      );
      await db.setBudget(1, DateTime(2026, 12), 40000, true);
      await db.createIou(
        'QA Person',
        30000,
        1,
        true,
        DateTime(2026, 12, 4),
        note: 'QA lent',
      );
      await db.createLoan(
        'QA Loan',
        'QA Lender',
        1,
        500000,
        1200,
        12,
        DateTime(2026, 12, 1),
        5,
        false,
        'QA loan',
      );
      await db.setting('profile_name', 'QA User');
      await db.setting('theme', 'light');
      await db.setting('glass_skin', 'cobalt');
      // Deliberately no welcome_completed: reopening must not reset to
      // onboarding when accounts exist (verified at widget level above).
      final balance = await db.eligibleBalance(DateTime(2099));
      final events = (await db.rows('SELECT COUNT(*) n FROM events'))
          .single['n'];
      await db.close();
      return balance + (events as int);
    }

    final before = await seedAndMeasure();
    final db = Ledger(NativeDatabase(file));
    addTearDown(db.close);
    await db.rows('SELECT 1');
    expect(await db.eligibleBalance(DateTime(2099)) + 6, before);
    expect(
      (await db.rows("SELECT value FROM settings WHERE key='profile_name'"))
          .single['value'],
      'QA User',
    );
    expect(
      (await db.rows("SELECT value FROM settings WHERE key='glass_skin'"))
          .single['value'],
      'cobalt',
    );
    expect(await db.rows('PRAGMA foreign_key_check'), isEmpty);
    expect(
      (await db.rows('PRAGMA integrity_check')).single.values.single,
      'ok',
    );
    expect(
      (await db.rows('PRAGMA user_version')).single.values.single,
      Ledger.currentSchema,
    );
  });
}
