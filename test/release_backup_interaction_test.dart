import 'dart:io';
import 'dart:async';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/data_tools.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/core/backup_io.dart';
import 'package:paisaro/core/backup.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/l10n/app_localizations.dart';

void main() {
  for (final mode in ['cancel-picker', 'invalid', 'cancel-preview']) {
    testWidgets('$mode leaves existing ledger untouched and unlocks restore', (
      tester,
    ) async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Keep this account', 556800);
      final before = await snapshot(db);
      final bytes = await encodeBackup(before);
      final pending = Completer<Uint8List?>();
      var picks = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: Brand.theme(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BackupPage(
            db: db,
            onChanged: () async {
              fail('No refresh on cancellation');
            },
            pickBackup: () {
              picks++;
              return pending.future;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final restore = find.widgetWithText(
        OutlinedButton,
        'Restore from backup',
      );
      final action = tester.widget<OutlinedButton>(restore).onPressed!;
      action();
      action();
      await tester.pump();
      expect(picks, 1);
      await tester.runAsync(() async {
        pending.complete(
          mode == 'cancel-picker'
              ? null
              : mode == 'invalid'
              ? Uint8List.fromList([1, 2, 3])
              : bytes,
        );
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      if (mode == 'cancel-preview') {
        expect(find.text('Restore preview'), findsOneWidget);
        await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
        await tester.pumpAndSettle();
      }
      expect(tester.widget<OutlinedButton>(restore).onPressed, isNotNull);
      expect((await snapshot(db))['tables'], before['tables']);
      expect(find.text('Backup restored'), findsNothing);
    });
  }

  test('restore preserves verified local export metadata atomically', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Original', 556800);
    final oldBackup = await snapshot(db);
    await db.setting('last_backup', '123456789');
    await db.setting('last_backup_records', '26');
    await db.post('expense', 250000, 1, category: 1);
    await restoreVerifiedBackup(db, oldBackup);
    expect(
      (await db.rows("SELECT value FROM settings WHERE key='last_backup'"))
          .single['value'],
      '123456789',
    );
    expect(
      (await db.rows(
        "SELECT value FROM settings WHERE key='last_backup_records'",
      )).single['value'],
      '26',
    );
    expect(
      (await db.rows('SELECT SUM(delta) n FROM entries')).single['n'],
      556800,
    );
    final bad = await snapshot(db);
    (bad['tables'] as Map)['entries'] = [
      {'event': 99999, 'account': 1, 'delta': -1},
    ];
    await expectLater(
      restoreVerifiedBackup(db, bad),
      throwsA(isA<BackupException>()),
    );
    expect(
      (await db.rows("SELECT value FROM settings WHERE key='last_backup'"))
          .single['value'],
      '123456789',
    );
    expect(
      (await db.rows('SELECT SUM(delta) n FROM entries')).single['n'],
      556800,
    );
  });
  testWidgets(
    'rapid repeated Export requests open exactly one password dialog',
    (tester) async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.rows('SELECT * FROM settings');
      await tester.pumpWidget(
        MaterialApp(
          theme: Brand.theme(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BackupPage(db: db, onChanged: () async {}),
        ),
      );
      await tester.pumpAndSettle();
      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Export backup'),
      );
      button.onPressed!();
      button.onPressed!();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(AlertDialog, skipOffstage: false), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Export backup'),
            )
            .onPressed,
        isNotNull,
      );
    },
  );

  for (final mode in ['cancel', 'failed-write', 'verified-export']) {
    test('$mode cannot record an unverified backup timestamp', () async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Disposable account', 12345);
      final root = Platform.isWindows
          ? Directory('${Platform.environment['LOCALAPPDATA']}/Temp/opencode')
          : Directory.systemTemp;
      final folder = await root.createTemp('paisaro-picker-test-');
      addTearDown(() => folder.delete(recursive: true));
      var calls = 0;
      Future<int?> export() => exportVerifiedBackup(
        db,
        save: (bytes) async {
          calls++;
          if (mode == 'cancel') return null;
          if (mode == 'failed-write') {
            throw const FileSystemException('Simulated insufficient storage');
          }
          final file = File('${folder.path}/fixture.paisaro');
          await file.writeAsBytes(bytes, flush: true);
          return file.uri;
        },
      );
      if (mode == 'failed-write') {
        await expectLater(export(), throwsA(isA<FileSystemException>()));
      } else {
        expect(await export(), mode == 'cancel' ? isNull : greaterThan(0));
      }
      expect(
        (await db.rows("SELECT * FROM settings WHERE key='last_backup'"))
            .isNotEmpty,
        mode == 'verified-export',
      );
      expect(
        (await db.rows('SELECT SUM(delta) n FROM entries')).single['n'],
        12345,
      );
      expect(calls, 1);
    });
  }
}
