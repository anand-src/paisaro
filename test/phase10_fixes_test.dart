import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/main.dart';

/// Phase 10 device finding: at 200 % text the bottom navigation and quick
/// actions broke words ("Report s", "Budget s"). Their label scale is capped.
void main() {
  testWidgets('navigation and quick-action labels cap their text scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank fixture', 100000);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [ledger.overrideWithValue(db)],
        child: const Paisaro(),
      ),
    );
    await tester.pumpAndSettle();

    for (final title in [
      'Home',
      'Accounts',
      'Reports',
      'Search',
      'Budgets',
      'Lending',
      'EMI',
      'Labels',
    ]) {
      final texts = tester.widgetList<Text>(find.text(title)).toList();
      expect(texts, isNotEmpty, reason: '$title is rendered');
      for (final element in find.text(title).evaluate()) {
        final text = element.widget as Text;
        final scaler = text.textScaler ?? MediaQuery.textScalerOf(element);
        expect(
          scaler.scale(100),
          lessThanOrEqualTo(135.5),
          reason: '$title must not scale past 1.35x and split a word',
        );
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
