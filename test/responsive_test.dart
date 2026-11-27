import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/main.dart';

void main() {
  for (final width in [320, 360, 390, 412, 480]) {
    for (final locale in ['en', 'hi']) {
      for (final dark in [false, true]) {
        for (final scale in [1.0, 1.5, 2.0]) {
          testWidgets(
            '$width $locale ${dark ? 'dark' : 'light'} at ${scale}x',
            (tester) async {
              tester.view.physicalSize = Size(width.toDouble(), 850);
              tester.view.devicePixelRatio = 1;
              tester.platformDispatcher.textScaleFactorTestValue = scale;
              addTearDown(tester.view.resetPhysicalSize);
              addTearDown(tester.view.resetDevicePixelRatio);
              addTearDown(
                tester.platformDispatcher.clearTextScaleFactorTestValue,
              );
              final db = Ledger(NativeDatabase.memory());
              addTearDown(db.close);
              await db.account(
                'Everyday account with a very long name',
                123456789,
              );
              await db.account('Travel cash', 10000, kind: 'Cash');
              await db.post('expense', 1234567, 1, category: 1, note: 'Lunch');
              await db.setting('language', locale);
              await db.setting('theme', dark ? 'dark' : 'light');
              await tester.pumpWidget(
                ProviderScope(
                  overrides: [ledger.overrideWithValue(db)],
                  child: const Paisaro(),
                ),
              );
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              for (final label
                  in locale == 'en'
                      ? ['Accounts', 'Reports', 'Search']
                      : ['खाते', 'रिपोर्ट', 'खोजें']) {
                final nav = find.text(label);
                expect(nav, findsWidgets);
                if (nav.evaluate().isNotEmpty) {
                  await tester.tap(nav.last);
                  await tester.pumpAndSettle();
                  expect(tester.takeException(), isNull, reason: label);
                }
              }
              await tester.pumpWidget(const SizedBox.shrink());
              await tester.pumpAndSettle();
            },
          );
        }
      }
    }
  }
}
