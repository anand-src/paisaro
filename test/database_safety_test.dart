import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/backup.dart';
import 'package:paisaro/core/backup_io.dart';
import 'package:paisaro/core/database.dart';
import 'package:sqlite3/sqlite3.dart' as raw; // ignore: depend_on_referenced_packages

void main() {
  test('restore re-arms alerts so reminders are scheduled on this device', () async {
    final source = Ledger(NativeDatabase.memory());
    addTearDown(source.close);
    await source.customStatement(
      "INSERT INTO alerts(event_key,kind,due,armed,seen) VALUES('backup/1','backup',123456,1,1)",
    );
    final data = await snapshot(source);
    final target = Ledger(NativeDatabase.memory());
    addTearDown(target.close);
    await restoreSnapshot(target, data);
    final row = (await target.rows('SELECT armed,seen FROM alerts')).single;
    expect(row['armed'], 0, reason: 'a restored notification is not armed here');
    expect(row['seen'], 1, reason: 'read state is still preserved');
  });

  test('a newer database is refused and is not relabelled as current', () async {
    final dir = await Directory.systemTemp.createTemp('paisaro-downgrade-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/book.sqlite');
    var db = Ledger(NativeDatabase(file));
    await db.rows('SELECT 1');
    await db.customStatement('PRAGMA user_version = 13');
    await db.close();

    db = Ledger(NativeDatabase(file));
    await expectLater(
      db.rows('SELECT 1'),
      throwsA(isA<StateError>()),
      reason: 'opening a newer database must fail loudly',
    );
    await db.close();

    final handle = raw.sqlite3.open(file.path);
    addTearDown(handle.close);
    expect(handle.select('PRAGMA user_version').single.values.single, 13);
  });

  test('restore keeps this device backup anchor', () async {
    final source = Ledger(NativeDatabase.memory());
    addTearDown(source.close);
    await source.setting('backup_anchor', '111');
    final data = await snapshot(source);
    final target = Ledger(NativeDatabase.memory());
    addTearDown(target.close);
    await target.setting('backup_anchor', '999');
    await restoreVerifiedBackup(target, data);
    expect(
      (await target.rows(
        "SELECT value FROM settings WHERE key='backup_anchor'",
      )).single['value'],
      '999',
    );
  });

  test('legacy secret settings are ignored instead of blocking a restore', () async {
    final source = Ledger(NativeDatabase.memory());
    addTearDown(source.close);
    await source.setting('language', 'hi');
    final data = await snapshot(source);
    final settings = ((data['tables'] as Map)['settings'] as List);
    settings.add({'key': 'lock_enabled', 'value': 'true'});
    final target = Ledger(NativeDatabase.memory());
    addTearDown(target.close);
    await restoreSnapshot(target, data);
    expect(
      await target.rows("SELECT * FROM settings WHERE key='lock_enabled'"),
      isEmpty,
    );
    expect(
      (await target.rows(
        "SELECT value FROM settings WHERE key='language'",
      )).single['value'],
      'hi',
    );
  });

  test('erase-all removes deleted financial text from the database file', () async {
    final dir = await Directory.systemTemp.createTemp('paisaro-erase-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/book.sqlite');
    final db = Ledger(NativeDatabase(file));
    await db.account('Bank', 100000000);
    for (var i = 0; i < 40; i++) {
      await db.post(
        'expense',
        100 + i,
        1,
        category: 1,
        note: 'SECRET_MARKER_$i${'x' * 2000}',
      );
    }
    await eraseEverything(db);
    await db.close();

    final leaked = dir
        .listSync()
        .whereType<File>()
        .any(
          (f) => latin1.decode(
            f.readAsBytesSync(),
            allowInvalid: true,
          ).contains('SECRET_MARKER_'),
        );
    expect(leaked, isFalse, reason: 'erased rows must not survive in free pages');
  });
}
