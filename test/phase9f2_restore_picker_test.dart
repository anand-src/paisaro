import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/data_tools.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/core/backup.dart';
import 'package:paisaro/app/reports.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/money.dart';
import 'package:paisaro/l10n/app_localizations.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

void main() {
  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 250)),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> waitForText(WidgetTester tester, String text) async {
    for (var i = 0; i < 12; i++) {
      await settle(tester);
      if (find.text(text).evaluate().isNotEmpty) return;
    }
    fail('Timed out waiting for "$text"');
  }

  for (final entry in {
    'zero-byte': Uint8List(0),
    'header-only': Uint8List.fromList([
      ...ascii.encode('PAISARO1'),
      1,
      0,
      0,
      0,
    ]),
  }.entries) {
    testWidgets('${entry.key} backup rejects generically and ledger intact', (
      tester,
    ) async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Destination bank', 250000);
      await db.post('expense', 12000, 1, category: 1, note: 'Destination tea');
      final before = await snapshot(db);
      final pending = Completer<Uint8List?>();

      await tester.pumpWidget(
        MaterialApp(
          theme: Brand.theme(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RestoreBackupPage(
            db: db,
            onChanged: () async {},
            pickBackup: () => pending.future,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(GlassAction, 'Choose file'));
      await tester.pump();
      await tester.runAsync(() async {
        pending.complete(entry.value);
        await Future<void>.delayed(const Duration(milliseconds: 40));
      });
      await tester.pump();
      // Damaged input shares the generic localized rejection; it must never
      // reach preview/confirmation or write the ledger.
      await waitForText(tester, 'This file is not a valid Paisaro backup');
      expect(find.text('Restore preview'), findsNothing);
      expect(find.text('Enter backup password'), findsNothing);
      expect((await snapshot(db))['tables'], before['tables']);

      await tester.tap(find.text('Close'));
      await tester.pump();
      await waitForText(tester, 'Choose file');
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
      expect(tester.takeException(), isNull);
    }, timeout: const Timeout(Duration(seconds: 60)));
  }

  testWidgets('Reports unselected period labels are readable in Light', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('UPI', 0, kind: 'UPI');
    final accounts = await db.rows('SELECT * FROM accounts');
    await tester.pumpWidget(
      MaterialApp(
        theme: Brand.theme(Brightness.light, skin: GlassSkin.ruby),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: GlassScope(
          skin: GlassSkin.ruby,
          brightness: Brightness.light,
          child: Reports(
            db: db,
            accounts: accounts,
            money: rupees,
            category: (v) => v,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final daily = tester.widget<Text>(find.text('Daily'));
    expect(daily.style?.color, const Color(0x991c1822));
    final weekly = tester.widget<Text>(find.text('Weekly'));
    expect(weekly.style?.color, const Color(0x991c1822));
    expect(tester.takeException(), isNull);
  });
}
