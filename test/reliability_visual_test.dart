import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/pin_panel.dart';
import 'package:paisaro/app/data_tools.dart';
import 'package:paisaro/app/loans.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/money.dart';
import 'package:paisaro/l10n/app_localizations.dart';

// Rendered Flutter widget evidence, NOT physical-device screenshots or goldens
// that replace behavioral assertions. Only disposable empty ledgers are used.
void main() {
  setUpAll(() async {
    for (final entry in {
      'Inter': 'assets/fonts/Inter.ttf',
      'NotoSansDevanagari': 'assets/fonts/NotoSansDevanagari.ttf',
      'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
    }.entries) {
      await (FontLoader(
        entry.key,
      )..addFont(rootBundle.load(entry.value))).load();
    }
  });
  for (final dark in [false, true]) {
    for (final page in ['lock', 'backup', 'loan-form', 'loan-custom']) {
      testWidgets('render $page ${dark ? 'dark' : 'light'} at 393dp', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final db = Ledger(NativeDatabase.memory());
        addTearDown(db.close);
        await db.rows('SELECT * FROM settings');
        if (page == 'loan-custom') {
          await db.account('Screenshot fixture (test only)', 0);
        }
        final key = GlobalKey();
        final Widget child = switch (page) {
          'lock' => PinPanel(
            length: 0,
            onDigit: (_) {},
            onDelete: () {},
            onUnlock: () {},
            onBiometric: () {},
          ),
          'backup' => BackupPage(db: db, onChanged: () async {}),
          _ => LoansPage(db: db, money: rupees),
        };
        await tester.pumpWidget(
          MaterialApp(
            theme: Brand.theme(dark ? Brightness.dark : Brightness.light),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) =>
                RepaintBoundary(key: key, child: child!),
            home: child,
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pumpAndSettle();
        if (page.startsWith('loan-')) {
          await tester.tap(find.byType(FloatingActionButton));
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)),
          );
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsOneWidget);
          if (page == 'loan-custom') {
            for (final entry in {
              0: 'Personal loan (test fixture)',
              1: 'Test lender',
              2: '100000',
              3: '12',
              4: '24',
            }.entries) {
              await tester.enterText(
                find.byType(TextFormField).at(entry.key),
                entry.value,
              );
            }
            final toggle = find.widgetWithText(SwitchListTile, 'Custom EMI');
            await tester.ensureVisible(toggle);
            await tester.tap(toggle);
            await tester.pumpAndSettle();
            await tester.enterText(find.byType(TextFormField).at(7), '6000');
            await tester.pumpAndSettle();
            await tester.ensureVisible(find.textContaining('Automatic EMI:'));
            await tester.pumpAndSettle();
          }
        }
        expect(tester.takeException(), isNull);
        await tester.runAsync(() async {
          final image =
              await (key.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage();
          try {
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final folder = Directory('docs/screenshots/reliability-widget');
            await folder.create(recursive: true);
            await File(
              '${folder.path}/$page-${dark ? 'dark' : 'light'}-393.png',
            ).writeAsBytes(bytes!.buffer.asUint8List());
          } finally {
            image.dispose();
          }
        });
      });
    }
  }
}
