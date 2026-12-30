import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/money.dart';
import 'package:paisaro/app/flows.dart';
import 'package:paisaro/main.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

/// V01: Home must paint exactly one balance in the hero at every intermediate
/// frame of an update. Before the fix an AnimatedSwitcher painted the outgoing
/// and incoming amounts on top of each other.
void main() {
  Future<Ledger> mount(WidgetTester tester, {int opening = 100000}) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank fixture', opening);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [ledger.overrideWithValue(db)],
        child: const Paisaro(),
      ),
    );
    await tester.pumpAndSettle();
    return db;
  }

  List<String> heroValues(WidgetTester tester) => tester
      .widgetList<GlassAmount>(
        find.descendant(
          of: find.byKey(const ValueKey('home-balance')),
          matching: find.byType(GlassAmount),
        ),
      )
      .map((w) => '${w.symbol}${w.whole}${w.fraction}')
      .toList();

  /// Pumps 16 ms frames for the whole update and asserts a single hero amount
  /// on every one of them.
  Future<void> pumpFrames(WidgetTester tester) async {
    for (var i = 0; i < 45; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(
        heroValues(tester),
        hasLength(1),
        reason:
            'exactly one painted balance at frame $i '
            '(found ${heroValues(tester)})',
      );
    }
  }

  Future<void> pumpUpdate(WidgetTester tester, Future<void> pending) async {
    await pumpFrames(tester);
    await pending;
    await tester.pumpAndSettle();
    expect(heroValues(tester), hasLength(1));
  }

  testWidgets('composer save never paints two balances', (tester) async {
    tester.view.physicalSize = const Size(412, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = await mount(tester);
    final dynamic state = tester.state(find.byType(Book));
    final sheet = state.form();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '250');
    await tester.tap(find.text('Food & Dining').first);
    await tester.pump();
    await tester.ensureVisible(find.text('Save expense'));
    await tester.tap(find.text('Save expense'));
    await pumpFrames(tester);
    // The composer stays open after posting; close it so form() completes.
    Navigator.of(tester.element(find.byType(TransactionComposer))).pop();
    await sheet;
    await tester.pumpAndSettle();
    expect(heroValues(tester).single, rupees(75000));
    expect((await db.history()).length, 1, reason: 'one posting per save');
  });

  testWidgets('rapid consecutive updates keep the latest value only', (
    tester,
  ) async {
    final db = await mount(tester);
    final dynamic state = tester.state(find.byType(Book));
    await db.post('expense', 200000, 1, category: 1);
    await db.post('income', 500000, 1, category: 14);
    await pumpUpdate(tester, state.load());
    expect(heroValues(tester).single, rupees(100000 + 500000 - 200000));
  });

  testWidgets('negative amount stays single', (tester) async {
    final db = await mount(tester, opening: 10000);
    final dynamic state = tester.state(find.byType(Book));
    await db.post('expense', 25000, 1, category: 1);
    await pumpUpdate(tester, state.load());
    expect(heroValues(tester).single, rupees(-15000));
  });

  testWidgets('long grouped amount stays single', (tester) async {
    await mount(tester, opening: 1234567890);
    expect(heroValues(tester).single, rupees(1234567890));
  });

  testWidgets('zero amount stays single', (tester) async {
    await mount(tester, opening: 0);
    expect(heroValues(tester).single, rupees(0));
  });

  testWidgets('masking removes the amount immediately, without a fade', (
    tester,
  ) async {
    await mount(tester);
    final dynamic state = tester.state(find.byType(Book));
    final pending = state.pref('hidden', 'true');
    for (var i = 0; i < 45; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(heroValues(tester), hasLength(1));
      expect(
        heroValues(tester).single,
        anyOf(rupees(100000), '••••'),
        reason: 'no half-faded old amount at frame $i',
      );
    }
    await pending;
    await tester.pumpAndSettle();
    expect(heroValues(tester), ['••••']);
  });
}
