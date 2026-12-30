import 'dart:async';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/data_tools.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/core/backup.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/l10n/app_localizations.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

void main() {
  const password = 'phase9f1-fixture';

  Future<Uint8List> encrypted(WidgetTester tester, Ledger db) async {
    final value = await tester.runAsync(
      () async => encodeBackup(await snapshot(db), password: password),
    );
    return value!;
  }

  Future<void> pumpRestore(
    WidgetTester tester,
    Ledger db,
    Future<Uint8List?> Function() pick,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: Brand.theme(Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: RestoreBackupPage(
          db: db,
          onChanged: () async {},
          pickBackup: pick,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 700)),
    );
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> waitForText(
    WidgetTester tester,
    String text, {
    int attempts = 12,
  }) async {
    for (var i = 0; i < attempts; i++) {
      await settle(tester);
      if (find.text(text).evaluate().isNotEmpty) return;
    }
    fail('Timed out waiting for "$text"');
  }

  Future<void> tapChoose(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(GlassAction, 'Choose file'));
    await tester.pump();
  }

  testWidgets('ten picker cancellations keep busy released and ledger intact', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Destination bank', 250000);
    await db.post('expense', 12000, 1, category: 1, note: 'Destination tea');
    final before = await snapshot(db);
    var calls = 0;
    final pending = <Completer<Uint8List?>>[];

    await pumpRestore(tester, db, () {
      calls++;
      final completer = Completer<Uint8List?>();
      pending.add(completer);
      return completer.future;
    });

    for (var i = 0; i < 10; i++) {
      await tapChoose(tester);
      expect(calls, i + 1);
      await tester.runAsync(() async {
        pending.last.complete(null);
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await settle(tester);
      expect(find.text('Choose file'), findsOneWidget);
      expect(
        tester
            .widget<GlassAction>(
              find.widgetWithText(GlassAction, 'Choose file'),
            )
            .onPressed,
        isNotNull,
      );
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect((await snapshot(db))['tables'], before['tables']);
    }
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('valid encrypted preview cancelled leaves ledger unchanged', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Destination bank', 250000);
    await db.account('Destination cash', 10000, kind: 'Cash');
    await db.post('transfer', 30000, 1, destination: 2);
    final before = await snapshot(db);
    final valid = await encrypted(tester, db);
    final pending = Completer<Uint8List?>();

    await pumpRestore(tester, db, () => pending.future);
    await tapChoose(tester);
    await tester.runAsync(() async {
      pending.complete(valid);
      await Future<void>.delayed(const Duration(milliseconds: 40));
    });
    await waitForText(tester, 'Enter backup password');
    await tester.enterText(find.byType(TextField), password);
    await tester.pump();
    tester.widget<FilledButton>(find.byType(FilledButton)).onPressed!();
    await tester.pump();
    await waitForText(tester, 'Restore preview');
    await tester.pumpAndSettle();
    expect(find.text('Restore'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await waitForText(tester, 'Choose file');
    expect((await snapshot(db))['tables'], before['tables']);
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(seconds: 60)));
}
