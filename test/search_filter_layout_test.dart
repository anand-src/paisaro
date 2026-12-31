import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/data_tools.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/profile.dart';
import 'package:paisaro/core/csv_io.dart';
import 'package:paisaro/app/flows.dart';
import 'package:paisaro/app/search_discovery.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/l10n/app_localizations.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

void main() {
  test('JSON backups never appear as CSV columns', () {
    expect(
      () => parseCsv('{"format":1,"schema":12,"data":[]}'),
      throwsA(isA<JsonInsteadOfCsv>()),
    );
  });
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
    (412.0, 1.0, Brightness.light, GlassSkin.ruby),
    (360.0, 1.0, Brightness.dark, GlassSkin.ruby),
    (320.0, 2.0, Brightness.light, GlassSkin.cobalt),
  ]) {
    testWidgets('Search and Filters alignment at $width and $scale', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 920);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Everyday', 100000);
      await db.post('expense', 12000, 1, category: 1);
      final boundary = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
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
            home: Scaffold(
              body: GlassCanvas(
                child: SearchDiscoveryPage(
                  db: db,
                  hidden: false,
                  revision: 0,
                  accounts: const [],
                  categories: const [],
                  labels: const [],
                  categoryName: (s) => s,
                  eventType: (s) => s,
                  onTransaction: (_) {},
                  onBack: () {},
                  onViewAll: (_) {},
                  onExport: (_) {},
                ),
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

      void checkChips() {
        final chips = find.byType(SearchFilterChip);
        expect(chips, findsWidgets);
        for (final chip in chips.evaluate()) {
          final item = find.byWidget(chip.widget);
          final label = find.descendant(of: item, matching: find.byType(Text));
          expect(
            tester.getCenter(label).dy,
            closeTo(tester.getCenter(item).dy, 0.5),
          );
          expect(tester.getSize(item).height, greaterThanOrEqualTo(48));
          final widget = chip.widget as SearchFilterChip;
          if (widget.selected != true) {
            expect(
              tester.widget<Text>(label).style!.color,
              GlassScope.of(chip).ink,
            );
          }
        }
      }

      await capture('search');
      checkChips();
      await tester.tap(find.text('All').first);
      await capture('filters');
      checkChips();
      final calendars = find.byWidgetPredicate(
        (w) => w is GlassGlyph && w.id == 'g6268583ae',
      );
      expect(calendars, findsNWidgets(2));
      for (final calendar in calendars.evaluate()) {
        final icon = find.byWidget(calendar.widget);
        final card = find
            .ancestor(of: icon, matching: find.byType(GlassPanel))
            .first;
        expect(
          tester.getRect(icon).left - tester.getRect(card).left,
          greaterThanOrEqualTo(20),
        );
        expect(
          tester.getCenter(icon).dy,
          closeTo(tester.getCenter(card).dy, 0.5),
        );
      }
      await tester.tap(find.text('Expense'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();
      expect(find.byType(FiltersSheet), findsNothing);
      expect(find.text('Expense'), findsOneWidget);
      final nav = tester.state<NavigatorState>(find.byType(Navigator));
      nav.push(
        MaterialPageRoute(
          builder: (_) =>
              ProfilePage(db: db, onContinue: () async {}, onLanguage: (_) {}),
        ),
      );
      await capture('profile');
      expect(
        tester.widget<TextField>(find.byType(TextField).last).cursorColor,
        GlassScope.of(tester.element(find.byType(ProfilePage))).link,
      );
      await tester.enterText(find.byType(TextFormField).last, 'Ananya Roy');
      await capture('initials');
      expect(find.text('AR'), findsOneWidget);
      nav.push(
        MaterialPageRoute(
          builder: (_) => CsvPage(
            db: db,
            onChanged: () async {},
            pickCsv: () async => utf8.encode(
              'Date,Time,Type,Amount,Account,Category,Note for this transaction with a very long descriptive title\n2026-01-02,10:20,expense,12,Everyday,Food,Lunch',
            ),
          ),
        ),
      );
      await capture('csv');
      expect(find.text('Choose file'), findsOneWidget);
      await tester.ensureVisible(find.text('Choose file'));
      await tester.tap(find.text('Choose file'));
      for (
        var i = 0;
        i < 100 && find.text('Column mapping').evaluate().isEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(find.text('Column mapping'), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, -380));
      await capture('mapping');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
