import 'dart:convert';
import 'dart:io';
import 'dart:ui' show FrameTiming;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/main.dart';

/// Frame budget in milliseconds at [refreshHz] (1000 / actualHz): about
/// 11.11 ms at 90 Hz, 16.67 ms at 60 Hz, 8.33 ms at 120 Hz.
double frameBudgetMs(double refreshHz) => 1000 / refreshHz;

/// A frame is over budget when its build OR its raster time exceeds
/// [budgetMs]. The two durations are alternative phases of the same frame
/// and are never added together.
bool frameExceedsBudget(Duration build, Duration raster, double budgetMs) =>
    build.inMicroseconds / 1000 > budgetMs ||
    raster.inMicroseconds / 1000 > budgetMs;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'native profile frames during warm navigation and history scrolling',
    (tester) async {
      final folder = await Directory.systemTemp.createTemp(
        'paisaro-native-profile-',
      );
      final db = Ledger(
        NativeDatabase.createInBackground(File('${folder.path}/ledger.sqlite')),
      );
      addTearDown(() async {
        await db.close();
        await folder.delete(recursive: true);
      });
      const opaque = bool.fromEnvironment('PAISARO_OPAQUE');
      const carousel = bool.fromEnvironment('PAISARO_UPGRADE');
      await db.setting('opaque_navigation', opaque.toString());
      await db.account('Profile bank', 10000000);
      await db.account('Profile cash', 10000, kind: 'Cash');
      const count = int.fromEnvironment('PAISARO_TX_COUNT', defaultValue: 80);
      await db.transaction(() async {
        await db.customStatement(
          """WITH RECURSIVE seq(n) AS (VALUES(0) UNION ALL SELECT n+1 FROM seq WHERE n+1<?)
          INSERT INTO events(kind,amount,source,category,note,stamp)
          SELECT CASE WHEN n%4=0 THEN 'income' ELSE 'expense' END,100+n,1,
          CASE WHEN n%4=0 THEN 14 ELSE 1 END,'Profile record '||n,? FROM seq""",
          [count, DateTime.now().millisecondsSinceEpoch],
        );
        await db.customStatement(
          "INSERT INTO entries(event,account,delta) SELECT id,1,CASE WHEN kind='expense' THEN -amount ELSE amount END FROM events WHERE kind IN ('income','expense')",
        );
      });
      final rss = <int>[ProcessInfo.currentRss];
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
      final refreshRates = <double>{};
      void sampleRefresh() {
        refreshRates.add(tester.view.display.refreshRate);
      }

      const tours = 8;
      const flings = 16;
      const pumpStep = Duration(milliseconds: 16);
      // Engine timing callbacks arrive in batches. Flush the warm-up batch before
      // registering, as the SDK's watchPerformance implementation does.
      await Future<void>.delayed(const Duration(seconds: 2));
      void collect(List<FrameTiming> value) {
        sampleRefresh();
        frames.addAll(value);
      }

      sampleRefresh();
      binding.addTimingsCallback(collect);
      addTearDown(() => binding.removeTimingsCallback(collect));
      for (var i = 0; i < tours; i++) {
        sampleRefresh();
        for (final tab in ['Accounts', 'Reports', 'Search', 'Home']) {
          await tester.tap(find.text(tab).last);
          await tester.pumpAndSettle(pumpStep);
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
      rss.add(ProcessInfo.currentRss);
      await tester.tap(find.text('Search').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('View all').last);
      await tester.pumpAndSettle();
      for (var i = 0; i < flings; i++) {
        sampleRefresh();
        await tester.fling(
          find.byKey(const PageStorageKey('transactions')),
          Offset(0, i.isEven ? -550 : 550),
          1200,
        );
        await tester.pumpAndSettle(pumpStep);
      }
      await Future<void>.delayed(const Duration(seconds: 2));
      sampleRefresh();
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
      final refreshHz = refreshRates.length == 1 ? refreshRates.single : null;
      final budgetMs = refreshHz != null && refreshHz.isFinite && refreshHz > 0
          ? frameBudgetMs(refreshHz)
          : null;
      final result = {
        'transactions': count,
        'refresh_hz': refreshHz,
        'observed_refresh_hz': refreshRates.toList(),
        'frame_budget_ms': budgetMs,
        'rss_samples': rss,
        'rss_bytes': ProcessInfo.currentRss,
        'opaque_navigation': opaque,
        'tab_tours': tours,
        'history_flings': flings,
        'carousel_swipes': carousel ? 2 * tours : 0,
        'pagination_taps': carousel ? 3 * tours : 0,
        'disable_animations': MediaQuery.disableAnimationsOf(
          tester.element(find.byType(Book)),
        ),
        'blur_present_after_sample': find
            .byType(BackdropFilter)
            .evaluate()
            .isNotEmpty,
        'frames': frames.length,
        'build_p50_ms': percentile(build, .5),
        'raster_p50_ms': percentile(raster, .5),
        'build_p95_ms': percentile(build, .95),
        'raster_p95_ms': percentile(raster, .95),
        'over_16_67_pct':
            100 *
            frames
                .where(
                  (f) =>
                      f.buildDuration.inMicroseconds > 16667 ||
                      f.rasterDuration.inMicroseconds > 16667,
                )
                .length /
            frames.length,
        'build_p90_ms': percentile(build, .9),
        'raster_p90_ms': percentile(raster, .9),
        'build_over_16_67_ms': build.where((v) => v > 16.67).length,
        'raster_over_16_67_ms': raster.where((v) => v > 16.67).length,
        // Active-refresh budget (1000 / actualHz). A frame counts once when
        // either phase exceeds it; build and raster are reported separately.
        'over_budget_pct': budgetMs == null
            ? null
            : 100 *
                  frames
                      .where(
                        (f) => frameExceedsBudget(
                          f.buildDuration,
                          f.rasterDuration,
                          budgetMs,
                        ),
                      )
                      .length /
                  frames.length,
        'build_over_budget_ms': budgetMs == null
            ? null
            : build.where((v) => v > budgetMs).length,
        'raster_over_budget_ms': budgetMs == null
            ? null
            : raster.where((v) => v > budgetMs).length,
        'scope':
            'Physical or virtual Android device (named in the driver evidence), '
            'private disk SQLite on background isolate, profile FrameTiming sample',
      };
      binding.reportData = result;
      // ignore: avoid_print
      print('PAISARO_FRAME_RESULT ${jsonEncode(result)}');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );
}
