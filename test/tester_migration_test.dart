import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/backup.dart';
import 'package:paisaro/core/database.dart';

void main() {
  test(
    'real v11 schema upgrades once without changing ledger or custom defaults',
    () async {
      final dir = await Directory.systemTemp.createTemp('paisaro-v11-');
      addTearDown(() => dir.delete(recursive: true));
      final sql = await File('test/fixtures/ledger_v11.sql').readAsString();
      final file = File('${dir.path}/ledger.sqlite');
      var db = Ledger(NativeDatabase(file, setup: (raw) => raw.execute(sql)));
      expect(await db.eligibleBalance(DateTime(2099)), 306800);
      final food = (await db.query('SELECT * FROM categories WHERE id=?', [
        1,
      ])).single;
      expect(food['name'], 'घर का खाना');
      expect(food['icon'], 2);
      expect(food['color'], 3);
      expect(food['is_default'], 1);
      expect(
        (await db.query('SELECT * FROM categories WHERE id=?', [
          21,
        ])).single['is_default'],
        0,
      );
      expect((await db.rows('SELECT * FROM budgets')).single['id'], 1);
      await db.close();
      db = Ledger(NativeDatabase(file));
      addTearDown(db.close);
      expect((await db.rows('SELECT * FROM categories')), hasLength(21));
      expect((await db.rows('SELECT * FROM entries')), hasLength(2));
      expect(await db.rows('PRAGMA foreign_key_check'), isEmpty);
      expect(
        (await db.rows('PRAGMA user_version')).single.values.single,
        Ledger.currentSchema,
      );
    },
  );

  test('v11 backup restores into v12 and remains editable', () async {
    final old = jsonDecode(
      await File('test/fixtures/ledger_v11_backup.json').readAsString(),
    ) as Map<String, dynamic>;
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await restoreSnapshot(db, old);
    expect(await db.eligibleBalance(DateTime(2099)), 306800);
    final row = (await db.budgets(DateTime(2026, 12))).single;
    await db.saveBudget(
      id: row['id'],
      category: row['category'],
      start: DateTime(2026, 11),
      amount: 500000,
      recurring: true,
    );
    expect((await db.rows('SELECT * FROM budgets')).single['amount'], 500000);
    await expectLater(db.removeCategory(1), throwsStateError);
  });
}
