import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/lock.dart';
import 'package:paisaro/l10n/app_localizations.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/main.dart';

// Encode the opaque UI render directly as a 24-bit RGB PNG.
Uint8List encodeOpaquePng(Uint8List rgba, int width, int height) {
  final rows = Uint8List(height * (1 + width * 3));
  for (var y = 0; y < height; y++) {
    final row = y * (1 + width * 3);
    for (var x = 0; x < width; x++) {
      final source = (y * width + x) * 4;
      if (rgba[source + 3] != 255)
        throw StateError('Screenshot must be opaque');
      final target = row + 1 + x * 3;
      rows[target] = rgba[source];
      rows[target + 1] = rgba[source + 1];
      rows[target + 2] = rgba[source + 2];
    }
  }
  int crc32(List<int> bytes) {
    var crc = 0xffffffff;
    for (final byte in bytes) {
      crc ^= byte;
      for (var bit = 0; bit < 8; bit++) {
        crc = (crc >> 1) ^ ((crc & 1) == 1 ? 0xedb88320 : 0);
      }
    }
    return (crc ^ 0xffffffff) & 0xffffffff;
  }

  Uint8List number(int value) =>
      (ByteData(4)..setUint32(0, value)).buffer.asUint8List();
  final png = BytesBuilder(copy: false)..add([137, 80, 78, 71, 13, 10, 26, 10]);
  void chunk(String name, List<int> data) {
    final tag = name.codeUnits;
    png.add(number(data.length));
    png.add(tag);
    png.add(data);
    png.add(number(crc32([...tag, ...data])));
  }

  chunk('IHDR', [...number(width), ...number(height), 8, 2, 0, 0, 0]);
  chunk('IDAT', ZLibEncoder().convert(rows));
  chunk('IEND', const []);
  return png.takeBytes();
}

// Store listing screenshots use a disposable in-memory sample ledger only.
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
  testWidgets('render current screens with sample data for the store listing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.setting('welcome_completed', 'true');
    await db.setting('profile_name', 'Asha');
    await db.account('Bank', 1000000, preferred: true);
    await db.account('Cash', 250000, kind: 'Cash');
    await db.post('income', 4500000, 1, category: 14, note: 'Sample salary');
    await db.post('expense', 125000, 1, category: 1, note: 'Sample lunch');
    await db.post('expense', 48000, 2, category: 2, note: 'Sample travel');

    final capture = GlobalKey();
    final theme = Brand.theme(Brightness.light);
    await tester.pumpWidget(
      RepaintBoundary(
        key: capture,
        child: ProviderScope(
          overrides: [ledger.overrideWithValue(db)],
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            routerConfig: router,
            theme: theme.copyWith(
              chipTheme: theme.chipTheme.copyWith(
                labelStyle: theme.chipTheme.labelStyle?.copyWith(
                  fontFamily: 'Inter',
                ),
              ),
            ),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) =>
                LockGate(child: child ?? const SizedBox.shrink()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/brand/logo.png'),
        capture.currentContext!,
      ),
    );
    await tester.pumpAndSettle();
    final directory = Directory('docs/play-store-assets/screenshots');
    directory.createSync(recursive: true);

    Future<void> save(String name) async {
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.runAsync(() async {
        final image =
            await (capture.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 3);
        try {
          final bytes = await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          await File('${directory.path}/$name.png').writeAsBytes(
            encodeOpaquePng(
              bytes!.buffer.asUint8List(),
              image.width,
              image.height,
            ),
          );
        } finally {
          image.dispose();
        }
      });
    }

    await save('01-home');
    for (final entry in {
      'Accounts': '02-accounts',
      'Reports': '03-reports',
      'Search': '04-search',
    }.entries) {
      await tester.tap(find.text(entry.key).last);
      await tester.pumpAndSettle();
      await save(entry.value);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
