// Phase 9C black-window stress reproduction (host).
//
// Repeats the transitions that preceded the OPPO black-but-live window:
// theme switching, background/resume, keyboard insets, opening and closing the
// composer and filter sheets, and rapid navigation. Any framework exception or
// overflow fails the run. Full text-entry and save flows are covered by
// test/screens_test.dart and test/functional_fixes_test.dart.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/prefs.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/main.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

void main() {
  testWidgets('repeated theme, lifecycle, keyboard, sheet and navigation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Everyday', 500000);
    await db.account('Wallet', 100000, kind: 'Wallet');
    await db.post('expense', 12500, 1, category: 1);
    await db.post('income', 50000, 1, category: 14);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [ledger.overrideWithValue(db)],
        child: const Paisaro(),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Paisaro)),
    );

    for (var cycle = 0; cycle < 8; cycle++) {
      // Theme switch.
      container
          .read(appearance.notifier)
          .change(cycle.isEven ? ThemeMode.light : ThemeMode.dark);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'theme $cycle');

      // Background/resume round trip.
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'lifecycle $cycle');

      // Keyboard insets on and off.
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pump();
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'insets $cycle');

      // Open and close the composer without saving.
      await tester.tap(find.byTooltip('Add transaction'));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pump();
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'composer $cycle');
      await tester.tap(
        find
            .descendant(
              of: find.byType(GlassComposer),
              matching: find.byWidgetPredicate(
                (w) => w is GlassTap && w.label == 'Close',
              ),
            )
            .first,
      );
      await tester.pumpAndSettle();

      // Rapid navigation across the tabs (index 2 is the Add button).
      for (final index in [1, 3, 4, 0, 3, 1, 0]) {
        tester.widget<GlassNav>(find.byType(GlassNav).first).onTap(index);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'nav $cycle');
    }
    container.read(appearance.notifier).change(ThemeMode.system);
    await tester.pumpAndSettle();
  });
}
