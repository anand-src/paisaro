import 'dart:convert';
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
  testWidgets(
    'native profile frames during warm navigation and history scrolling',
    (tester) async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      const opaque = bool.fromEnvironment('PAISARO_OPAQUE');
      const carousel = bool.fromEnvironment('PAISARO_UPGRADE');
      await db.setting('opaque_navigation', opaque.toString());
      await db.account('Profile bank', 10000000);
      await db.account('Profile cash', 10000, kind: 'Cash');
      for (var i = 0; i < 80; i++) {
        await db.post(
          i % 4 == 0 ? 'income' : 'expense',
          100 + i,
          1,
          category: i % 4 == 0 ? 14 : 1,
          note: 'Profile record $i',
        );
      }
      await tester.pumpWidget(
        ProviderScope(
          overrides: [ledger.overrideWithValue(db)],
          child: const Paisaro(),
        ),
      );
      await tester.pumpAndSettle();
      for (final tab in ['Accounts', 'Reports', 'Search', 'Home']) {
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
      }
      final frames = <FrameTiming>[];
      // Engine timing callbacks arrive in batches. Flush the warm-up batch before
      // registering, as the SDK's watchPerformance implementation does.
      await Future<void>.delayed(const Duration(seconds: 2));
      void collect(List<FrameTiming> value) => frames.addAll(value);
      binding.addTimingsCallback(collect);
      for (var i = 0; i < 3; i++) {
        for (final tab in ['Accounts', 'Reports', 'Search', 'Home']) {
          await tester.tap(find.text(tab).last);
          await tester.pumpAndSettle();
          if (carousel && tab == 'Accounts') {
            await tester.tap(find.byKey(const ValueKey('account-page-1')));
            await tester.pumpAndSettle();
            await tester.fling(
              find.byType(PageView),
              const Offset(-300, 0),
              700,
            );
            await tester.pumpAndSettle();
            final dynamic state = tester.state(find.byType(Book));
            expect(state.selectedAccount['name'], 'Profile cash');
            expect(state.accountEvents, isEmpty);
            await tester.fling(
              find.byType(PageView),
              const Offset(300, 0),
              700,
            );
            await tester.pumpAndSettle();
            expect(state.selectedAccount['name'], 'Profile bank');
            expect(state.accountEvents, isNotEmpty);
            await tester.tap(find.byKey(const ValueKey('account-page-2')));
            await tester.pumpAndSettle();
            expect(state.selectedAccount['name'], 'Profile cash');
            await tester.tap(find.byKey(const ValueKey('account-page-1')));
            await tester.pumpAndSettle();
            expect(state.selectedAccount['name'], 'Profile bank');
          }
        }
      }
      await tester.tap(find.text('Search').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('View all').last);
      await tester.pumpAndSettle();
      for (var i = 0; i < 6; i++) {
        await tester.fling(
          find.byKey(const PageStorageKey('transactions')),
          Offset(0, i.isEven ? -550 : 550),
          1200,
        );
        await tester.pumpAndSettle();
      }
      await Future<void>.delayed(const Duration(seconds: 2));
      binding.removeTimingsCallback(collect);
      expect(
        frames,
        isNotEmpty,
        reason:
            'No native FrameTimings were delivered; FPS cannot be certified.',
      );
      double percentile(List<double> values, double p) {
        values.sort();
        return values[((values.length - 1) * p).round()];
      }

      final build = frames
          .map((f) => f.buildDuration.inMicroseconds / 1000)
          .toList();
      final raster = frames
          .map((f) => f.rasterDuration.inMicroseconds / 1000)
          .toList();
      final result = {
        'opaque_navigation': opaque,
        'carousel_swipes': carousel ? 6 : 0,
        'pagination_taps': carousel ? 6 : 0,
        'disable_animations': MediaQuery.disableAnimationsOf(
          tester.element(find.byType(Book)),
        ),
        'blur_present_after_sample': find
            .byType(BackdropFilter)
            .evaluate()
            .isNotEmpty,
        'frames': frames.length,
        'build_p90_ms': percentile(build, .9),
        'raster_p90_ms': percentile(raster, .9),
        'build_over_16_67_ms': build.where((v) => v > 16.67).length,
        'raster_over_16_67_ms': raster.where((v) => v > 16.67).length,
        'scope': 'API37 x86_64 emulator; after-only profile sample, not physical-device FPS certification',
      };
      binding.reportData = result;
      // ignore: avoid_print
      print('PAISARO_FRAME_RESULT ${jsonEncode(result)}');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
