import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/alerts.dart';
import 'package:paisaro/app/budgets.dart';
import 'package:paisaro/app/labels.dart';
import 'package:paisaro/app/lending.dart';
import 'package:paisaro/app/loans.dart';
import 'package:paisaro/app/settings.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/main.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

/// Stress ledger: extreme amounts, negative card balance, long names/notes.
Future<Ledger> stressLedger({String language = 'en'}) async {
  final db = Ledger(NativeDatabase.memory());
  if (language != 'en') await db.setting('language', language);
  await db.account(
    'A very long bank account name that keeps going and going',
    9999999999,
  );
  await db.account('Cash', 1, kind: 'Cash');
  await db.account(
    'Credit card with an extremely long display name',
    15000000000,
    kind: 'Credit',
    creditLimit: 20000000000,
  );
  await db.post(
    'income',
    9999999999,
    1,
    category: 14,
    note: 'A very long income description with many words and a reference number 1234567890',
  );
  await db.post(
    'expense',
    9999999999,
    1,
    category: 1,
    note: 'A very long expense description with many words and a reference number 0987654321',
  );
  await db.post('transfer', 500000, 1, destination: 2);
  await db.setBudget(1, DateTime.now(), 100000, true);
  await db.createLoan(
    'Home loan with a very long name for layout stress',
    'A very long lender name for layout stress',
    1,
    100000000,
    1200,
    24,
    DateTime(2026, 1),
    5,
    true,
    'Fixture only',
  );
  await db.createIou(
    'A person with a very long name',
    500000,
    1,
    true,
    DateTime(2026, 1),
  );
  await db.saveGroup(label: true, name: 'A very long label name', color: 1);
  return db;
}

void main() {
  // Real glyph metrics: the default test font underestimates text width.
  setUpAll(() async {
    for (final (family, asset) in [
      ('Inter', 'assets/fonts/Inter.ttf'),
      ('NotoSansDevanagari', 'assets/fonts/NotoSansDevanagari.ttf'),
    ]) {
      final loader = FontLoader(family)..addFont(rootBundle.load(asset));
      await loader.load();
    }
  });

  final configs = <(double, double, double, bool)>[
    // All requested widths at normal and 2x text.
    for (final width in [
      320.0,
      360.0,
      375.0,
      390.0,
      412.0,
      430.0,
      600.0,
      800.0,
    ])
      (width, 900.0, 1.0, false),
    for (final width in [
      320.0,
      360.0,
      375.0,
      390.0,
      412.0,
      430.0,
      600.0,
      800.0,
    ])
      (width, 900.0, 2.0, false),
    // Intermediate scales at the two extremes.
    for (final scale in [1.15, 1.30, 1.50])
      for (final width in [320.0, 390.0]) (width, 900.0, scale, false),
    // Dark theme check.
    (390.0, 900.0, 1.0, true),
    (390.0, 900.0, 2.0, true),
    // Landscape.
    (800.0, 400.0, 1.0, false),
    (800.0, 400.0, 2.0, false),
  ];

  testWidgets('stress matrix: dashboard, accounts, reports, search, composer', (
    tester,
  ) async {
    final db = await stressLedger();
    addTearDown(db.close);
    for (final (width, height, scale, dark) in configs) {
      final tag = '${width.toInt()}x${height.toInt()} @${scale}x dark=$dark';
      tester.view.physicalSize = Size(width, height);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [ledger.overrideWithValue(db)],
          child: const Paisaro(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'home $tag');

      await tester.tap(find.text('Accounts').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'accounts $tag');

      await tester.tap(find.text('Reports').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'reports $tag');

      await tester.tap(find.text('Search').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'search $tag');

      await tester.tap(find.byTooltip('Add transaction'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'composer $tag');
      await tester.tap(find.byTooltip('Close').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'composer close $tag');
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
  });

  testWidgets('module pages at the narrow and wide extremes', (tester) async {
    final db = await stressLedger();
    addTearDown(db.close);
    for (final (width, scale) in [(320.0, 2.0), (800.0, 2.0), (320.0, 1.0)]) {
      final tag = '${width.toInt()} @${scale}x';
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [ledger.overrideWithValue(db)],
          child: const Paisaro(),
        ),
      );
      await tester.pumpAndSettle();
      // The app shares one global GoRouter across pumps, so the previous
      // configuration's tab can survive. Return to Home explicitly.
      final navigation = tester.widget<GlassNav>(
        find.byType(GlassNav),
      );
      if (navigation.index != 0) {
        navigation.onTap(0);
        await tester.pumpAndSettle();
      }
      expect(find.text('More'), findsOneWidget, reason: 'More entry $tag');
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      for (final (module, type) in [
        ('Budgets', Budgets),
        ('EMI & loans', LoansPage),
        ('Lending & IOUs', LendingPage),
        ('Labels', LabelsPage),
        ('Reminders', AlertsPage),
        ('Settings', SettingsPage),
      ]) {
        final entry = find.text(module).last;
        await tester.ensureVisible(entry);
        await tester.pumpAndSettle();
        await tester.tap(entry);
        await tester.pumpAndSettle();
        final exception = tester.takeException();
        if (exception is FlutterError) debugPrint(exception.toStringDeep());
        expect(exception, isNull, reason: '$module $tag');
        expect(
          find.byType(type),
          findsOneWidget,
          reason: 'tapping $module did not open $type $tag',
        );
        final glassBack = find.byWidgetPredicate(
          (w) => w is GlassTap && w.label == 'Back',
        );
        final materialBack = find.byType(BackButton);
        expect(
          glassBack.evaluate().isNotEmpty || materialBack.evaluate().isNotEmpty,
          isTrue,
          reason: 'no back button after opening $module $tag',
        );
        if (glassBack.evaluate().isNotEmpty) {
          await tester.tap(glassBack.first);
        } else {
          await tester.tap(materialBack);
        }
        await tester.pumpAndSettle();
        await tester.pump();
      }
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });

  testWidgets('Hindi at 320dp and 2x on every primary tab', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    final db = await stressLedger(language: 'hi');
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [ledger.overrideWithValue(db)],
        child: const Paisaro(),
      ),
    );
    await tester.pumpAndSettle();
    for (var index = 0; index < 4; index++) {
      tester
          .widget<GlassNav>(find.byType(GlassNav))
          .onTap(index);
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'hindi destination $index',
      );
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}
