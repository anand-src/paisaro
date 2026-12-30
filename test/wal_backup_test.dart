import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/backup.dart';
import 'package:paisaro/core/backup_io.dart';
import 'package:paisaro/core/database.dart';

/// WAL was enabled in Phase 7. These tests prove that backup and restore use a
/// logical snapshot of committed data - never a raw copy of the database file,
/// which could omit rows still sitting in the write-ahead log.
void main() {
  late Directory dir;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('paisaro-wal-');
  });
  tearDown(() => dir.delete(recursive: true));

  test('a file database runs in WAL mode', () async {
    final db = Ledger(NativeDatabase(File('${dir.path}/book.sqlite')));
    addTearDown(db.close);
    expect(await db.rows('SELECT 1'), isNotEmpty);
    expect(
      (await db.rows('PRAGMA journal_mode')).single.values.single,
      'wal',
    );
  });

  test('backup immediately after a commit keeps the newest rows', () async {
    final file = File('${dir.path}/book.sqlite');
    final db = Ledger(NativeDatabase(file));
    addTearDown(db.close);
    await db.account('Bank', 100000);
    await db.post('expense', 12345, 1, category: 1, note: 'recent commit');

    // Taken while the database is open, right after the write.
    final data = await snapshot(db);
    final events = ((data['tables'] as Map)['events'] as List)
        .cast<Map<String, dynamic>>();
    expect(events.where((e) => e['note'] == 'recent commit'), hasLength(1));

    final target = Ledger(NativeDatabase.memory());
    addTearDown(target.close);
    await restoreVerifiedBackup(target, data);
    expect(await target.eligibleBalance(DateTime(2099)), 87655);
    expect(
      (await target.rows('PRAGMA integrity_check')).single.values.single,
      'ok',
    );
    expect(await target.rows('PRAGMA foreign_key_check'), isEmpty);
  });

  test('a second connection reads a just-committed transaction', () async {
    final file = File('${dir.path}/book.sqlite');
    final writer = Ledger(NativeDatabase(file));
    addTearDown(writer.close);
    await writer.account('Bank', 100000);
    await writer.post('income', 5000, 1, category: 14, note: 'committed');
    final reader = Ledger(NativeDatabase(file));
    addTearDown(reader.close);
    expect(
      (await reader.history(query: 'committed')).single['amount'],
      5000,
    );
  });

  test('an interrupted write leaves no partial records', () async {
    final file = File('${dir.path}/book.sqlite');
    final db = Ledger(NativeDatabase(file));
    addTearDown(db.close);
    await db.account('Bank', 100000);
    await expectLater(
      db.transaction(() async {
        await db.post('expense', 777, 1, category: 1, note: 'interrupted');
        throw StateError('process died before commit');
      }),
      throwsStateError,
    );
    expect(await db.history(query: 'interrupted'), isEmpty);
    expect(await db.rows('PRAGMA foreign_key_check'), isEmpty);
  });

  test('restart after close keeps committed rows and stays consistent', () async {
    final file = File('${dir.path}/book.sqlite');
    var db = Ledger(NativeDatabase(file));
    await db.account('Bank', 100000);
    await db.post('expense', 25000, 1, category: 1, note: 'before restart');
    await db.close();

    db = Ledger(NativeDatabase(file));
    addTearDown(db.close);
    expect(await db.eligibleBalance(DateTime(2099)), 75000);
    expect(
      (await db.history(query: 'before restart')).single['amount'],
      25000,
    );
    expect(
      (await db.rows('PRAGMA integrity_check')).single.values.single,
      'ok',
    );
    expect(await db.rows('PRAGMA foreign_key_check'), isEmpty);
  });

  test('a legacy v11 backup restores into a WAL database', () async {
    final old =
        jsonDecode(
              await File('test/fixtures/ledger_v11_backup.json').readAsString(),
            )
            as Map<String, dynamic>;
    final target = Ledger(NativeDatabase(File('${dir.path}/book.sqlite')));
    addTearDown(target.close);
    await restoreSnapshot(target, old);
    expect(await target.eligibleBalance(DateTime(2099)), 306800);
    expect(
      (await target.rows('PRAGMA integrity_check')).single.values.single,
      'ok',
    );
  });
}
