import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';
// ignore: depend_on_referenced_packages
import 'package:sqlite3/sqlite3.dart' as raw;

/// In-place upgrade proof at the database level: a v11 ledger with every
/// feature family seeded keeps its records, links, reminders, exact paise
/// balances and preferences after the v11 -> v12 migration (and a restart).
/// The Play-installed upgrade still needs the disposable device in §6.
void main() {
  test(
    'v11 ledger with all feature families survives the in-place upgrade',
    () async {
      final dir = await Directory.systemTemp.createTemp('paisaro-upgrade-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/book.sqlite');
      final sql = await File('test/fixtures/ledger_v11.sql').readAsString();

      final seed = raw.sqlite3.open(file.path);
      seed.execute(sql);
      for (final statement in [
        "INSERT INTO accounts(id,name,kind,archived,included,preferred,bank_id,icon,color,holder,last_four,currency,accent) VALUES(3,'Legacy card','Credit',0,0,0,NULL,3,2,'','','INR',0)",
        'INSERT INTO cards(account,credit_limit,cycle,due) VALUES(3,10000000,5,15)',
        "INSERT INTO events(id,kind,amount,source,destination,category,note,stamp) VALUES(3,'transfer',100000,1,2,NULL,'move',1795939278300)",
        'INSERT INTO entries(event,account,delta) VALUES(3,1,-100000)',
        'INSERT INTO entries(event,account,delta) VALUES(3,2,100000)',
        "INSERT INTO events(id,kind,amount,source,destination,category,note,stamp) VALUES(4,'loan',500000,1,NULL,NULL,'loan',1795939278400)",
        'INSERT INTO entries(event,account,delta) VALUES(4,1,500000)',
        "INSERT INTO loans(id,name,lender,account,principal,rate,months,start,due_day,notes,disbursement) VALUES(1,'Car','Bank',1,500000,120,6,1795939278400,5,'',4)",
        'INSERT INTO installments(loan,number,due,principal,interest,paid,principal_event,interest_event) VALUES(1,1,1796025678400,80000,10000,NULL,NULL,NULL)',
        "INSERT INTO events(id,kind,amount,source,destination,category,note,stamp) VALUES(5,'lend',120000,1,NULL,13,'iou',1795939278500)",
        'INSERT INTO entries(event,account,delta) VALUES(5,1,-120000)',
        "INSERT INTO ious(id,person,due) VALUES(5,'Asha',1796025678500)",
        'INSERT INTO event_labels(event,label) VALUES(2,1)',
        "INSERT INTO alerts(event_key,kind,due,seen,active,armed) VALUES('loan/1/1','emi',1796025678400,1,1,1)",
        "INSERT INTO settings(key,value) VALUES('theme','dark'),('hidden','true'),('lock_enabled','true'),('profile_name','Anand'),('welcome_completed','true'),('notify_emi','true')",
      ]) {
        seed.execute(statement);
      }

      // Canonical dump of every v11 column before the upgrade.
      final tables = seed
          .select(
            "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' AND name NOT LIKE 'android_%' ORDER BY name",
          )
          .map((r) => r['name'] as String)
          .toList();
      final before = <String, ({List<String> columns, Set<String> rows})>{};
      for (final table in tables) {
        final columns = seed
            .select('PRAGMA table_info($table)')
            .map((r) => r['name'] as String)
            .toList();
        before[table] = (columns: columns, rows: _dump(seed, table, columns));
      }
      seed.close();

      var db = Ledger(NativeDatabase(file));
      await db.rows('SELECT 1');
      // Exact money after the transfer, the loan proceeds and the IOU.
      expect(await db.eligibleBalance(DateTime(2099)), 586800);
      expect(
        (await db.rows('SELECT remaining FROM iou_balances'))
            .single['remaining'],
        120000,
      );
      expect(
        (await db.rows('SELECT * FROM cards')).single['credit_limit'],
        10000000,
      );
      expect((await db.rows('SELECT * FROM alerts')).single['armed'], 1);
      expect(
        (await db.rows("SELECT value FROM settings WHERE key='lock_enabled'"))
            .single['value'],
        'true',
      );
      await db.close();

      // Restart: an already-upgraded schema 12 database reopens unchanged.
      db = Ledger(NativeDatabase(file));
      addTearDown(db.close);
      expect(
        (await db.rows('PRAGMA user_version')).single.values.single,
        Ledger.currentSchema,
      );
      expect(await db.rows('PRAGMA foreign_key_check'), isEmpty);

      final check = raw.sqlite3.open(file.path);
      addTearDown(check.close);
      for (final table in before.keys) {
        final snapshot = before[table]!;
        expect(
          _dump(check, table, snapshot.columns),
          snapshot.rows,
          reason: 'v11 rows in $table must survive the upgrade unchanged',
        );
      }
      // New schema columns get safe defaults, and only the canonical defaults
      // are marked as such.
      expect(
        check
            .select('SELECT is_default FROM categories WHERE id IN(1,14,21)')
            .map((r) => r['is_default'])
            .toList(),
        [1, 1, 0],
      );
      expect(
        check.select('SELECT id FROM budgets').map((r) => r['id']).toList(),
        [1],
      );
    },
  );
}

Set<String> _dump(raw.Database db, String table, List<String> columns) => db
    .select('SELECT ${columns.join(',')} FROM $table')
    .map((row) => columns.map((c) => '${row[c]}').join('|'))
    .toSet();
