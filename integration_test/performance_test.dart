import 'dart:ui' show FrameTiming;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/main.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final opaque in [false, true]) {
    testWidgets('native frame timings: ${opaque ? 'opaque' : 'glass'}', (
      tester,
    ) async {
      final db = Ledger(NativeDatabase.memory());
      await db.account('Benchmark bank', 100000000);
      await db.account('Benchmark cash', 50000, kind: 'Cash');
      await db.setting('opaque_navigation', opaque.toString());
      await db.setting('theme', 'light');
      final stamp = DateTime.now().millisecondsSinceEpoch;
      await db.customStatement(
        '''WITH RECURSIVE seq(n) AS (
        VALUES(1) UNION ALL SELECT n+1 FROM seq WHERE n<1000
        ) INSERT INTO events(kind,amount,source,category,note,stamp)
        SELECT 'expense',100+n,1,1,'Benchmark '||n,?-n*1000 FROM seq''',
        [stamp],
      );
      await db.customStatement(
        'INSERT INTO entries(event,account,delta) SELECT id,1,-amount FROM events WHERE kind=\'expense\'',
      );
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [ledger.overrideWithValue(db)],
          child: const Paisaro(),
        ),
      );
      await tester.pumpAndSettle();
      // watchPerformance's on-device GC connection is incompatible with DDS
      // loopback forwarding on this SDK. FrameTiming needs no VM connection;
      // CPU/GC timelines are captured by tester_profile_driver on the host.
      final frames = <FrameTiming>[];
      void collect(List<FrameTiming> timings) => frames.addAll(timings);
      await Future<void>.delayed(const Duration(seconds: 2));
      binding.addTimingsCallback(collect);
      try {
        for (var i = 0; i < 6; i++) {
          await tester.tap(find.text('Search').last);
          await tester.pumpAndSettle();
          await tester.tap(find.widgetWithText(TextButton, 'View all').last);
          await tester.pumpAndSettle();
          await tester.fling(
            find.byKey(const PageStorageKey('transactions')),
            const Offset(0, -450),
            1000,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Accounts').last);
          await tester.pumpAndSettle();
          await tester.fling(find.byType(PageView), const Offset(-300, 0), 700);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Home').last);
          await tester.pumpAndSettle();
        }
        await Future<void>.delayed(const Duration(seconds: 2));
      } finally {
        binding.removeTimingsCallback(collect);
      }
      expect(
        frames,
        isNotEmpty,
        reason: 'Engine FrameTimings must be delivered',
      );
      final build = frames.map((f) => f.buildDuration.inMicroseconds).toList()
        ..sort();
      final raster = frames.map((f) => f.rasterDuration.inMicroseconds).toList()
        ..sort();
      binding.reportData ??= {};
      binding.reportData![opaque ? 'opaque' : 'glass'] = {
        'frames': frames.length,
        'build_p95_ms': build[((build.length - 1) * .95).round()] / 1000,
        'raster_p95_ms': raster[((raster.length - 1) * .95).round()] / 1000,
        'scope':
            'Functional integration run; use profile driver for benchmarks',
      };
      await tester.pumpWidget(const SizedBox.shrink());
      await db.close();
    });
  }
}
