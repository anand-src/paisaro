import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

import '../integration_test/refinement_frames_test.dart' as perf;

/// Builds a synthetic [ui.FrameTiming] with the given phase durations.
ui.FrameTiming _frame(int buildMs, int rasterMs) {
  const base = 0;
  final buildStart = base + 1000;
  final buildFinish = buildStart + buildMs * 1000;
  final rasterStart = buildFinish + 500;
  final rasterFinish = rasterStart + rasterMs * 1000;
  return ui.FrameTiming(
    vsyncStart: base,
    buildStart: buildStart,
    buildFinish: buildFinish,
    rasterStart: rasterStart,
    rasterFinish: rasterFinish,
    rasterFinishWallTime: rasterFinish,
  );
}

void main() {
  test('frame budget is 1000 / actualHz', () {
    expect(perf.frameBudgetMs(60), closeTo(16.667, 0.01));
    expect(perf.frameBudgetMs(90), closeTo(11.111, 0.01));
    expect(perf.frameBudgetMs(120), closeTo(8.333, 0.01));
  });

  test('a 13 ms build exceeds the 90 Hz budget but fits at 60 Hz', () {
    final frame = _frame(13, 5);
    expect(
      perf.frameExceedsBudget(
        frame.buildDuration,
        frame.rasterDuration,
        perf.frameBudgetMs(90),
      ),
      isTrue,
    );
    expect(
      perf.frameExceedsBudget(
        frame.buildDuration,
        frame.rasterDuration,
        perf.frameBudgetMs(60),
      ),
      isFalse,
    );
  });

  test('build and raster are not added together', () {
    // 8 + 8 = 16 ms combined, but each phase fits the 90 Hz budget.
    final frame = _frame(8, 8);
    expect(
      perf.frameExceedsBudget(
        frame.buildDuration,
        frame.rasterDuration,
        perf.frameBudgetMs(90),
      ),
      isFalse,
    );
    // A slow raster alone still counts the frame once.
    final slowRaster = _frame(5, 12);
    expect(
      perf.frameExceedsBudget(
        slowRaster.buildDuration,
        slowRaster.rasterDuration,
        perf.frameBudgetMs(90),
      ),
      isTrue,
    );
  });
}
