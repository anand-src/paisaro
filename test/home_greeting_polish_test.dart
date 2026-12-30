import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/l10n/app_localizations.dart';
import 'package:paisaro/l10n/home_greeting.dart';
import 'package:paisaro/main.dart';

void main() {
  test('greeting follows local time and trims the optional name', () {
    const en = Locale('en');
    const hi = Locale('hi');
    expect(
      homeGreeting(en, DateTime(2026, 1, 1, 11, 59), '  Asha  '),
      'Good morning, Asha',
    );
    expect(homeGreeting(en, DateTime(2026, 1, 1, 12), ''), 'Good afternoon');
    expect(homeGreeting(en, DateTime(2026, 1, 1, 17), null), 'Good evening');
    expect(homeGreeting(hi, DateTime(2026, 1, 1, 9), 'आशा'), 'सुप्रभात, आशा');
    expect(homeGreeting(hi, DateTime(2026, 1, 1, 12), null), 'नमस्कार');
    expect(homeGreeting(hi, DateTime(2026, 1, 1, 17), null), 'शुभ संध्या');
    expect(
      nextGreetingChange(DateTime(2026, 1, 1, 11, 59)),
      DateTime(2026, 1, 1, 12),
    );
    expect(
      nextGreetingChange(DateTime(2026, 1, 1, 12)),
      DateTime(2026, 1, 1, 17),
    );
    expect(nextGreetingChange(DateTime(2026, 1, 1, 17)), DateTime(2026, 1, 2));
  });

  test('greeting translations match the ARB resources', () {
    for (final language in ['en', 'hi']) {
      final arb = jsonDecode(
        File('lib/l10n/app_$language.arb').readAsStringSync(),
      ) as Map<String, dynamic>;
      for (final entry in {
        'greetingMorning': 9,
        'greetingAfternoon': 12,
        'greetingEvening': 17,
      }.entries) {
        expect(
          homeGreeting(
            Locale(language),
            DateTime(2026, 1, 1, entry.value),
            null,
          ),
          arb[entry.key],
        );
      }
    }
  });

  for (final locale in ['en', 'hi']) {
    for (final dark in [false, true]) {
      testWidgets(
        'Home header stays intact at 320dp, 2x, $locale dark=$dark',
        (tester) async {
          tester.view.physicalSize = const Size(320, 1000);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final db = Ledger(NativeDatabase.memory());
          addTearDown(db.close);
          await db.account('Fixture', 0);
          await db.setting('language', locale);
          await db.setting('theme', dark ? 'dark' : 'light');
          await tester.pumpWidget(
            ProviderScope(
              overrides: [ledger.overrideWithValue(db)],
              child: const Paisaro(),
            ),
          );
          await tester.pumpAndSettle();
          // The greeting was replaced by the Paisaro brand header; the
          // responsive guarantee (no overflow at 320 dp / 2x) still applies.
          final s = AppLocalizations.of(tester.element(find.text('Paisaro')));
          expect(find.text('Paisaro'), findsOneWidget);
          expect(find.byTooltip(s.editProfile), findsOneWidget);
          expect(find.byTooltip(s.settings), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    }
  }
}
