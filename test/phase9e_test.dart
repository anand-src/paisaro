import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/lock.dart';
import 'package:paisaro/app/pin_panel.dart';
import 'package:paisaro/app/report_period.dart';
import 'package:paisaro/app/reports.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/lock_session.dart';
import 'package:paisaro/core/money.dart';
import 'package:paisaro/l10n/app_localizations.dart';
import 'package:paisaro/main.dart';
import 'package:paisaro_glass/paisaro_glass.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Fixed local "today" for the acceptance scenario: Thu 24 Dec 2026, 18:00.
DateTime _fakeNow() => DateTime(2026, 12, 24, 18);

void main() {
  group('ReportPeriod calendar boundaries', () {
    test('containing day/week/month for Thu 24 Dec 2026', () {
      final now = _fakeNow();
      expect(ReportPeriod.containing('day', now).start, DateTime(2026, 12, 24));
      expect(
        ReportPeriod.containing('week', now).start,
        DateTime(2026, 12, 21),
      );
      expect(
        ReportPeriod.containing('week', now).endExclusive,
        DateTime(2026, 12, 28),
      );
      expect(
        ReportPeriod.containing('month', now).start,
        DateTime(2026, 12, 1),
      );
      expect(
        ReportPeriod.containing('month', now).endExclusive,
        DateTime(2027),
      );
    });

    test('Sunday still belongs to the week starting the previous Monday', () {
      final sunday = DateTime(2026, 12, 27, 23, 59);
      expect(
        ReportPeriod.containing('week', sunday).start,
        DateTime(2026, 12, 21),
      );
      final monday = DateTime(2026, 12, 28);
      expect(
        ReportPeriod.containing('week', monday).start,
        DateTime(2026, 12, 28),
      );
    });

    test('month offsets handle Jan 31, leap day and year rollover', () {
      final jan = ReportPeriod.containing('month', DateTime(2026, 1, 31));
      expect(jan.start, DateTime(2026));
      expect(jan.offset(1).start, DateTime(2026, 2));
      expect(jan.offset(-1).start, DateTime(2025, 12));
      final leap = ReportPeriod.containing('month', DateTime(2028, 2, 29));
      expect(leap.endExclusive, DateTime(2028, 3));
      expect(leap.offset(1).start, DateTime(2028, 3));
    });

    test('week offset crosses into the next year', () {
      final week = ReportPeriod.containing('week', DateTime(2026, 12, 31));
      expect(week.start, DateTime(2026, 12, 28));
      expect(week.offset(1).start, DateTime(2027, 1, 4));
      expect(week.bucketKey, '2026-12-28');
      expect(ReportPeriod.containing('month', _fakeNow()).bucketKey, '2026-12');
      expect(
        ReportPeriod.containing('day', _fakeNow()).bucketKey,
        '2026-12-24',
      );
    });

    test('endExclusive is the first instant of the next period', () {
      final day = ReportPeriod.containing('day', _fakeNow());
      expect(day.endExclusive, DateTime(2026, 12, 25));
      expect(day.range.end, DateTime(2026, 12, 24));
      final month = ReportPeriod.containing('month', _fakeNow());
      expect(month.range.end, DateTime(2026, 12, 31));
    });
  });

  group('LockSession transient inactive', () {
    test('shade pull (inactive) never starts the background timeout', () {
      var elapsed = Duration.zero;
      final session = LockSession(elapsed: () => elapsed)
        ..start()
        ..configure(enabled: true, timeout: const Duration(minutes: 1));
      expect(session.phase, LockPhase.locked);
      session.beginAuthentication();
      expect(session.finishAuthentication(true), isTrue);
      expect(session.phase, LockPhase.unlocked);

      // Notification shade / Quick Settings: inactive for a long time.
      session.inactive();
      elapsed += const Duration(minutes: 10);
      session.resume();
      expect(session.phase, LockPhase.unlocked);
      expect(session.foreground, isTrue);

      // A genuine background stint past the timeout still locks.
      session.background();
      elapsed += const Duration(minutes: 2);
      session.resume();
      expect(session.phase, LockPhase.locked);
    });
  });

  testWidgets('Reports chips always select the period containing today', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('UPI', 0, kind: 'UPI');
    final lunchId = await db.post(
      'expense',
      25000,
      1,
      category: 1,
      note: 'Lunch',
      date: DateTime(2026, 12, 24, 12),
    );
    final accounts = await db.rows('SELECT * FROM accounts');
    var now = _fakeNow();

    Widget app(int revision) => MaterialApp(
      theme: Brand.theme(Brightness.dark),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Reports(
        db: db,
        accounts: accounts,
        money: rupees,
        category: (v) => v,
        revision: revision,
        clock: () => now,
      ),
    );
    await tester.pumpWidget(app(0));
    await tester.pumpAndSettle();

    // Fresh Reports defaults to the current month.
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('₹0.00'), findsWidgets);
    expect(find.text('₹250.00'), findsWidgets);
    expect(find.text('−₹250.00'), findsOneWidget);

    // Daily and Weekly select the periods containing today (24 Dec).
    await tester.tap(find.text('Daily'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Dec 24'), findsOneWidget);
    expect(find.text('−₹250.00'), findsOneWidget);

    await tester.tap(find.text('Weekly'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Dec 21'), findsOneWidget);
    expect(find.textContaining('Dec 27'), findsOneWidget);
    expect(find.text('−₹250.00'), findsOneWidget);

    // Next is disabled in the current period and the guard refuses to move.
    await tester.tap(find.text('Monthly'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Next month'));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);

    // Browse back to November, then tap Daily: today must win (the
    // 1–2 month jump regression anchored the chip to the browsed range).
    await tester.tap(find.bySemanticsLabel('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('₹250.00'), findsNothing);

    await tester.tap(find.text('Daily'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Dec 24'), findsOneWidget);
    expect(find.text('−₹250.00'), findsOneWidget);

    // Repeat Daily → Weekly → Monthly rapidly; the latest tap wins.
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.text('Weekly'));
      await tester.pump();
      await tester.tap(find.text('Monthly'));
      await tester.pump();
      await tester.tap(find.text('Daily'));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.textContaining('Dec 24'), findsOneWidget);

    // Income on 22 Dec: outside Daily, inside Weekly and Monthly.
    await db.post(
      'income',
      100000,
      1,
      category: 14,
      date: DateTime(2026, 12, 22, 10),
    );
    await tester.pumpWidget(app(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Weekly'));
    await tester.pumpAndSettle();
    expect(find.text('₹1,000.00'), findsWidgets);
    expect(find.text('₹250.00'), findsWidgets);
    expect(find.text('₹750.00'), findsOneWidget); // net +750

    await tester.tap(find.text('Daily'));
    await tester.pumpAndSettle();
    expect(find.text('₹0.00'), findsWidgets); // no income today
    expect(find.text('−₹250.00'), findsOneWidget);

    // Edit Lunch ₹250 → ₹300 through the public ledger APIs; totals and
    // lists refresh without restarting the app.
    await db.remove(lunchId);
    final editedId = await db.post(
      'expense',
      30000,
      1,
      category: 1,
      note: 'Lunch',
      date: DateTime(2026, 12, 24, 12),
    );
    await tester.pumpWidget(app(2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Weekly'));
    await tester.pumpAndSettle();
    expect(find.text('₹300.00'), findsWidgets);
    expect(find.text('₹700.00'), findsOneWidget); // net +700

    // Delete it; Weekly falls back to income only.
    await db.remove(editedId);
    await tester.pumpWidget(app(3));
    await tester.pumpAndSettle();
    expect(find.text('₹300.00'), findsNothing);
    expect(find.text('₹1,000.00'), findsWidgets);

    await db.post(
      'expense',
      4200,
      1,
      category: 1,
      date: DateTime(2026, 12, 25, 12),
    );
    await tester.tap(find.text('Daily'));
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    now = DateTime(2026, 12, 25, 18);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.textContaining('Dec 25'), findsOneWidget);
    expect(find.text('−₹42.00'), findsOneWidget);

    now = DateTime(2026, 12, 26);
    await tester.pump(const Duration(hours: 6));
    await tester.pumpAndSettle();
    expect(find.textContaining('Dec 26'), findsOneWidget);
    expect(find.text('−₹42.00'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Previous month'));
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    now = DateTime(2026, 12, 27);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.textContaining('Dec 25'), findsOneWidget);
    expect(find.text('−₹42.00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home reference rows and tappable Cash Flow card', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('UPI', 1000000, kind: 'UPI');
    await db.setting('welcome_completed', 'true');
    final now = DateTime.now();
    await db.post(
      'expense',
      25000,
      1,
      category: 1,
      note: 'Lunch',
      date: DateTime(now.year, now.month, now.day, 12),
    );
    await db.post(
      'income',
      45000,
      1,
      category: 14,
      date: DateTime(now.year, now.month, now.day, 11),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [ledger.overrideWithValue(db)],
        child: const Paisaro(),
      ),
    );
    await tester.pumpAndSettle();

    // Reference row identity: category title, "UPI · Lunch" subtitle,
    // signed amounts in consistent decimals.
    expect(find.text('Food & Dining'), findsWidgets);
    expect(find.textContaining('UPI · Lunch'), findsOneWidget);
    expect(find.text('−₹250.00'), findsOneWidget);
    expect(find.text('+₹450.00'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);

    // Cash Flow card: distinct Income/Expenses columns, one tap target.
    final cashFlow = find.textContaining('Cash flow');
    expect(cashFlow, findsWidgets);
    await tester.scrollUntilVisible(
      cashFlow.first,
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const PageStorageKey('home')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Income'), findsWidgets);
    expect(find.text('Expenses'), findsWidgets);
    final monthLabel = MaterialLocalizations.of(
      tester.element(find.text('Today')),
    ).formatMonthYear(now);
    await tester.tap(cashFlow.first);
    await tester.pumpAndSettle();

    // Opens fresh Monthly Reports (current month, all accounts).
    expect(find.text(monthLabel), findsOneWidget);
    expect(find.text('₹250.00'), findsWidgets);

    // Back returns to Home with the feed intact.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsOneWidget);
    expect(find.textContaining('UPI · Lunch'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('inactive shade shows a neutral preview, never the logo', (
    tester,
  ) async {
    const storage = FlutterSecureStorage();
    await storage.write(key: 'lock_enabled', value: 'true');
    await storage.write(key: 'lock_bio', value: 'true');
    await storage.write(key: 'lock_hash', value: 'mock-hash');
    await storage.write(key: 'lock_timeout_seconds', value: '600');
    const channel = MethodChannel('plugins.flutter.io/local_auth');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'isDeviceSupported') return true;
      if (call.method == 'getAvailableBiometrics') return ['fingerprint'];
      if (call.method == 'authenticate') return true;
      return false;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(
      MaterialApp(
        theme: Brand.theme(Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (_, child) => LockGate(child: child!),
        home: const Scaffold(body: Text('secret-ledger-amount')),
      ),
    );
    await tester.pumpAndSettle();
    expect(lockController.session.phase, LockPhase.locked);

    // Unlock, then pull the notification shade (transient inactive).
    await tester.tap(find.byIcon(Icons.fingerprint));
    await tester.pumpAndSettle();
    expect(lockController.session.phase, LockPhase.unlocked);
    expect(find.text('secret-ledger-amount').hitTestable(), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    // Neutral preview: no logo image, and the content is not interactive.
    expect(find.byType(Image), findsNothing);
    expect(find.byType(PinPanel), findsNothing);
    expect(find.text('secret-ledger-amount').hitTestable(), findsNothing);

    // Resumed a moment later: same unlocked screen, no new challenge.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(lockController.session.phase, LockPhase.unlocked);
    expect(find.text('secret-ledger-amount').hitTestable(), findsOneWidget);
    expect(find.byType(PinPanel), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('light glass panels are opaque and unblurred; dark keeps blur', (
    tester,
  ) async {
    final boundary = GlobalKey();
    Widget panel(Brightness brightness, {GlassSkin skin = GlassSkin.ruby}) =>
        MaterialApp(
          home: GlassScope(
            skin: skin,
            brightness: brightness,
            child: Scaffold(
              body: RepaintBoundary(
                key: boundary,
                child: const ColoredBox(
                  color: Colors.black,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GlassPanel(
                        blur: true,
                        light: true,
                        child: SizedBox.square(dimension: 48),
                      ),
                      GlassPanel(child: SizedBox.square(dimension: 48)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
    await tester.pumpWidget(panel(Brightness.light));
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsNothing);
    final centers = tester.getRect(find.byType(GlassPanel).first).center;
    final second = tester.getRect(find.byType(GlassPanel).last).center;
    Future<List<int>?> readCenters() => tester.runAsync(() async {
      final image = await tester
          .renderObject<RenderRepaintBoundary>(find.byKey(boundary))
          .toImage();
      try {
        final bytes = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        return [
          for (final center in [centers, second])
            bytes.getUint32(
              (center.dy.toInt() * image.width + center.dx.toInt()) * 4,
            ),
        ];
      } finally {
        image.dispose();
      }
    });
    // Ruby in light mode stays warm blush, never neutral white or grey haze.
    expect(await readCenters(), [0xfbeff3ff, 0xf9e4eaff]);

    await tester.pumpWidget(panel(Brightness.light, skin: GlassSkin.cobalt));
    await tester.pumpAndSettle();
    expect(await readCenters(), [0xf2f7ffff, 0xe6effbff]);
    final rubyTheme = Brand.theme(Brightness.light, skin: GlassSkin.ruby);
    expect(rubyTheme.scaffoldBackgroundColor, const Color(0xfff7e8ec));
    expect(rubyTheme.colorScheme.surface, const Color(0xfffbeff3));
    expect(
      rubyTheme.colorScheme.surfaceContainerHighest,
      const Color(0xfffbeff3),
    );
    expect(rubyTheme.colorScheme.primary, const Color(0xffc21833));
    expect(
      Brand.theme(Brightness.light, skin: GlassSkin.cobalt).colorScheme.primary,
      const Color(0xff3554d6),
    );

    await tester.pumpWidget(panel(Brightness.dark));
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsOneWidget);
  });
}
