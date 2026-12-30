// Phase 9B visual-consistency matrix: both glass skins in light and dark,
// including the System theme mode, on every primary tab.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/main.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

Future<Ledger> seededLedger({
  String? skin,
  String? theme,
  String language = 'en',
}) async {
  final db = Ledger(NativeDatabase.memory());
  await db.account('Everyday', 1234567);
  await db.account('Card', 0, kind: 'Credit', creditLimit: 200000);
  await db.account('Savings', 0);
  await db.post('expense', 12550, 1, category: 1, note: 'Lunch with the team');
  await db.post('income', 500000, 1, category: 14, note: 'Salary');
  await db.post('transfer', 25000, 1, destination: 3);
  if (skin != null) await db.setting('glass_skin', skin);
  if (theme != null) await db.setting('theme', theme);
  if (language != 'en') await db.setting('language', language);
  return db;
}

Future<void> pumpVariant(
  WidgetTester tester, {
  required String skin,
  required String theme,
  required Brightness platform,
  String language = 'en',
  double width = 390,
  double scale = 1,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  tester.platformDispatcher.platformBrightnessTestValue = platform;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

  final db = await seededLedger(skin: skin, theme: theme, language: language);
  addTearDown(db.close);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [ledger.overrideWithValue(db)],
      child: const Paisaro(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    for (final (family, asset) in [
      ('Inter', 'assets/fonts/Inter.ttf'),
      ('NotoSansDevanagari', 'assets/fonts/NotoSansDevanagari.ttf'),
    ]) {
      final loader = FontLoader(family)..addFont(rootBundle.load(asset));
      await loader.load();
    }
  });

  for (final (skin, theme, platform, expectedBrightness) in [
    ('ruby', 'dark', Brightness.light, Brightness.dark),
    ('ruby', 'light', Brightness.dark, Brightness.light),
    ('cobalt', 'dark', Brightness.light, Brightness.dark),
    ('cobalt', 'light', Brightness.dark, Brightness.light),
    // System mode follows the platform brightness.
    ('ruby', 'system', Brightness.dark, Brightness.dark),
    ('cobalt', 'system', Brightness.light, Brightness.light),
  ]) {
    testWidgets('$skin $theme on every primary tab', (tester) async {
      await pumpVariant(tester, skin: skin, theme: theme, platform: platform);
      final tag = '$skin/$theme/platform=$platform';

      // The persisted choice really reached the render tree.
      final scope = tester.widget<GlassScope>(find.byType(GlassScope).first);
      expect(scope.skin, skin == 'cobalt' ? GlassSkin.cobalt : GlassSkin.ruby);
      expect(scope.brightness, expectedBrightness, reason: tag);
      expect(
        Theme.of(tester.element(find.byType(GlassNav).first)).brightness,
        expectedBrightness,
        reason: tag,
      );

      for (final index in [0, 1, 3, 4]) {
        tester.widget<GlassNav>(find.byType(GlassNav).first).onTap(index);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'tab $index $tag');
      }

      // The account card and a transaction row render with data in this skin.
      tester.widget<GlassNav>(find.byType(GlassNav).first).onTap(0);
      await tester.pumpAndSettle();
      expect(find.text('Everyday'), findsWidgets, reason: tag);
    });
  }

  testWidgets('Hindi cobalt light at 320dp and 1.3x', (tester) async {
    await pumpVariant(
      tester,
      skin: 'cobalt',
      theme: 'light',
      platform: Brightness.light,
      language: 'hi',
      width: 320,
      scale: 1.3,
    );
    for (final index in [0, 1, 3, 4]) {
      tester.widget<GlassNav>(find.byType(GlassNav).first).onTap(index);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'hindi tab $index');
      final labels = find.descendant(
        of: find.byType(GlassNav),
        matching: find.byType(Text),
      );
      expect(labels, findsNWidgets(4));
      for (final text in labels.evaluate()) {
        expect(
          (text.renderObject! as RenderParagraph).didExceedMaxLines,
          isFalse,
        );
      }
    }
  });
}
