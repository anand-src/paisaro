import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/settings.dart';
import 'package:paisaro/app/prefs.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/l10n/app_localizations.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

void main() {
  setUpAll(() async {
    final fonts =
        jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
    for (final family in fonts) {
      final loader = FontLoader(family['family'] as String);
      for (final font in family['fonts']) {
        loader.addFont(rootBundle.load(font['asset'] as String));
      }
      await loader.load();
    }
  });
  for (final (width, scale, brightness, skin) in [
    (412.0, 1.0, Brightness.light, GlassSkin.cobalt),
    (360.0, 1.0, Brightness.dark, GlassSkin.ruby),
    (320.0, 2.0, Brightness.light, GlassSkin.cobalt),
  ]) {
    testWidgets('Settings navigation and appearance at $width and $scale', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 920);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.setting('profile_name', 'Ananya Roy');
      await db.account('Everyday', 100000, preferred: true);
      await db.account('Savings', 50000);
      final accounts = await db.accountBalances(DateTime.now());
      final boundary = GlobalKey();
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(glassSkin.notifier).change(skin);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: RepaintBoundary(
            key: boundary,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: Brand.theme(brightness, skin: skin),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (ctx, child) => MediaQuery(
                data: MediaQuery.of(ctx)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: GlassScope(
                  skin: skin,
                  brightness: brightness,
                  child: child!,
                ),
              ),
              home: SettingsPage(
                db: db,
                accounts: accounts,
                hidden: false,
                money: (v) => v.toString(),
                category: (v) => v,
                onChanged: () async {},
              ),
            ),
          ),
        ),
      );
      Future<void> capture(String name) async {
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (!const bool.fromEnvironment('CAPTURE_UI')) return;
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pumpAndSettle();
        final render = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(boundary),
        );
        await tester.runAsync(() async {
          final image = await render.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          await Directory('build/ui-check').create(recursive: true);
          await File('build/ui-check/$name-${width.toInt()}.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
        });
      }

      await capture('settings');
      expect(find.text('Appearance'), findsOneWidget);
      await tester.tap(find.text('Appearance'));
      await capture('appearance');
      await tester.tap(
        find.text(skin == GlassSkin.ruby ? 'Cobalt Blue' : 'Ruby Black'),
      );
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(container.read(glassSkin), skin);
      if (width == 412) {
        await tester.tap(find.text('Appearance'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ruby Black'));
        await tester.tap(find.text('Light'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Apply appearance'));
        for (
          var i = 0;
          i < 60 && container.read(glassSkin) != GlassSkin.ruby;
          i++
        ) {
          await tester.pump(const Duration(milliseconds: 30));
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
        }
        await tester.pumpAndSettle();
        expect(container.read(glassSkin), GlassSkin.ruby);
        expect(container.read(appearance), ThemeMode.light);
        expect(find.text('Light · Ruby Black'), findsOneWidget);
        expect(
          (await db.rows("SELECT value FROM settings WHERE key='glass_skin'"))
              .single['value'],
          'ruby',
        );
      }
      await tester.scrollUntilVisible(
        find.text('Default account').hitTestable(),
        180,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Default account'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Savings').hitTestable(), 120);
      await tester.tap(find.text('Savings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Set default'));
      await tester.pumpAndSettle();
      expect(find.text('Savings'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Erase all data').hitTestable(),
        180,
      );
      await capture('settings-bottom');
      expect(find.text('Data management'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
