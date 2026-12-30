import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/main.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

void main() {
  testWidgets('composer uses the phone keyboard and commits one expense', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 100000);
    await db.setting('welcome_completed', 'true');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [ledger.overrideWithValue(db)],
        child: const Paisaro(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add transaction').last);
    await tester.pumpAndSettle();
    expect(find.byType(GlassComposer), findsOneWidget);

    // The owner chose the phone keyboard: no app-rendered keypad exists.
    expect(find.byType(GlassKeypad), findsNothing);
    final amountField = find.byKey(const ValueKey('transaction-amount'));
    expect(amountField, findsOneWidget);
    await tester.enterText(amountField, '450.50');
    await tester.pumpAndSettle();
    expect(find.text('450.50'), findsOneWidget);

    // The note editor belongs to the draft. Saving it must not post, close
    // the composer or show a receipt.
    await tester.tap(find.text('Note'));
    await tester.pumpAndSettle();
    expect(find.text('Save note'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Line one\nLine two');
    await tester.tap(find.text('Save note'));
    await tester.pumpAndSettle();
    expect(find.byType(GlassComposer), findsOneWidget);
    expect(find.text('Transaction saved'), findsNothing);
    expect((await db.history()).length, 0);

    final category = find.descendant(
      of: find.byType(GlassCategories),
      matching: find.byKey(const ValueKey('1')),
    );
    await tester.ensureVisible(category);
    await tester.tap(category);
    await tester.pumpAndSettle();

    final save = find.text('Save expense');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    final history = await db.history();
    expect(history.length, 1);
    expect(history.single['amount'], 45050);
    expect(history.single['kind'], 'expense');
    expect(history.single['note'], 'Line one\nLine two');
    expect(tester.takeException(), isNull);
  });
}
