import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/health.dart';

void main() {
  test('a healthy ledger reports no issues', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 100000);
    await db.account('Cash', 0);
    await db.post('expense', 500, 1, category: 1, note: 'Tea');
    await db.post('transfer', 1000, 1, destination: 2);
    expect(await checkHealth(db), isEmpty);
  });

  test('duplicates are reported and never deleted automatically', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 100000);
    final date = DateTime(2026, 11, 1, 10);
    await db.post('expense', 500, 1, category: 1, note: 'Tea', date: date);
    await db.post('expense', 500, 1, category: 1, note: 'Tea', date: date);
    final issues = await checkHealth(db);
    expect(issues.map((e) => e.code), contains('duplicate'));
    final duplicate = issues.firstWhere((e) => e.code == 'duplicate');
    expect(duplicate.event, isNotNull);
    expect((await db.rows('SELECT COUNT(*) n FROM events')).single['n'], 3);
  });

  test(
    'broken references, transfers and category kinds are explained',
    () async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Bank', 100000);
      await db.account('Cash', 0);

      await db.customStatement('PRAGMA foreign_keys=OFF');
      await db.customStatement(
        "INSERT INTO events(kind,amount,source,destination,note,stamp) VALUES('transfer',1000,1,NULL,'',?)",
        [DateTime(2026, 11, 1).millisecondsSinceEpoch],
      );
      await db.customStatement(
        "INSERT INTO events(kind,amount,source,category,note,stamp) VALUES('income',1000,1,1,'',?)",
        [DateTime(2026, 11, 2).millisecondsSinceEpoch],
      );
      await db.customStatement('PRAGMA foreign_keys=ON');

      final codes = (await checkHealth(db)).map((e) => e.code).toSet();
      expect(codes, containsAll(['brokenTransfer', 'categoryKind']));
      expect((await db.rows('SELECT COUNT(*) n FROM events')).single['n'], 3);
    },
  );

  test('invalid stored amounts and unknown kinds are detected', () async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 100000);

    await db.customStatement('PRAGMA ignore_check_constraints=ON');
    await db.customStatement(
      "INSERT INTO events(kind,amount,source,note,stamp) VALUES('expense',0,1,'',?)",
      [DateTime(2026, 11, 1).millisecondsSinceEpoch],
    );
    await db.customStatement(
      "INSERT INTO events(kind,amount,source,note,stamp) VALUES('mystery',10,1,'',?)",
      [DateTime(2026, 11, 2).millisecondsSinceEpoch],
    );
    await db.customStatement('PRAGMA ignore_check_constraints=OFF');

    final codes = (await checkHealth(db)).map((e) => e.code).toSet();
    expect(
      codes,
      containsAll(['invalidAmount', 'unknownKind', 'missingEntries']),
    );
  });
}
