import 'dart:convert';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/daily_feed.dart';
import 'package:paisaro/app/lock.dart';
import 'package:paisaro/app/settings.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/money.dart';
import 'package:paisaro/l10n/app_localizations.dart';

void main() {
  testWidgets('Home view all action is right aligned and has a touch target', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DailyHomeFeed(
            db: db,
            revision: 0,
            initial: const [],
            header: const SizedBox.shrink(),
            row: (_) => const SizedBox.shrink(),
            onViewAll: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = find.widgetWithText(TextButton, 'View all');
    final bounds = tester.getRect(button);
    expect(
      bounds.right,
      greaterThan(
        tester.view.physicalSize.width / tester.view.devicePixelRatio - 40,
      ),
    );
    expect(bounds.height, greaterThanOrEqualTo(44));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'disabled app lock hides its preview and resumes without losing child',
    (tester) async {
      const storage = FlutterSecureStorage();
      await storage.deleteAll();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (_, child) => LockGate(child: child!),
          home: const Scaffold(body: Text('Private content')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Private content'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(lockController.session.protected, isTrue);
      expect(find.text('Private content').hitTestable(), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(lockController.session.protected, isFalse);
      expect(find.text('Private content'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('settings displays saved profile and refreshes after editing', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.setting('profile_name', 'Asha');
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(const Color(0xff008800), ui.BlendMode.src);
    final picture = recorder.endRecording();
    final bytes = await tester.runAsync(() async {
      final image = await picture.toImage(4, 4);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return png!.buffer.asUint8List();
    });
    picture.dispose();
    await db.setting('profile_photo', base64Encode(bytes!));
    var changes = 0;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SettingsPage(
            db: db,
            accounts: const [],
            hidden: false,
            money: rupees,
            category: (v) => v,
            onChanged: () async {
              changes++;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Asha'), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is Image && w.image is MemoryImage),
      findsOneWidget,
    );
    await tester.tap(find.text('Asha'));
    await tester.pumpAndSettle();
    final edit = find.bySemanticsLabel('Edit profile').first;
    await tester.ensureVisible(edit);
    await tester.tap(edit);
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Maya');
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Maya'), findsOneWidget);
    expect(changes, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
