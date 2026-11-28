// Run with: flutter test tools/create_android_restore_fixture.dart
// Writes synthetic data only, outside the repository, for Android SAF checks.
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/backup.dart';
import 'package:paisaro/core/database.dart';

void main() {
  test('write a synthetic Android restore acceptance fixture', () async {
    final folder = Directory(
      Platform.environment['PAISARO_FIXTURE_DIR'] ??
          '${Platform.environment['LOCALAPPDATA']}/Temp/opencode',
    );
    await folder.create(recursive: true);
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('QA bank', 1000000);
    await db.account('QA cash', 25000, kind: 'Cash');
    await db.customStatement(
      "INSERT INTO labels(id,name,color) VALUES(1,'QA label',2)",
    );
    final now = DateTime.now();
    await db.post(
      'expense',
      12550,
      1,
      category: 1,
      note: 'QA lunch',
      labels: {1},
    );
    await db.post(
      'income',
      50000,
      1,
      category: 14,
      note: 'QA income',
      date: DateTime(now.year, now.month, now.day - 1, 10),
    );
    await db.post('transfer', 20000, 1, destination: 2);
    await db.createLoan(
      'QA loan',
      'QA lender',
      1,
      100000,
      1200,
      12,
      DateTime(2026, 1),
      5,
      true,
      'Synthetic acceptance data',
    );
    await db.payInstallment(1, 1, 1, DateTime(2026, 2, 5));
    await db.setting('profile_name', 'QA profile');
    await db.setting('welcome_completed', 'true');
    final data = await snapshot(db);
    final bytes = await encodeBackup(data);
    await File('${folder.path}/paisaro-qa-fixture.paisaro')
        .writeAsBytes(bytes, flush: true);
    await File('${folder.path}/paisaro-qa-invalid.paisaro')
        .writeAsString('not a Paisaro backup');
    final report = {
      'counts': validateSnapshot(data).counts,
      'balances': await db.rows(
        'SELECT a.name,COALESCE(SUM(e.delta),0) balance FROM accounts a LEFT JOIN entries e ON e.account=a.id GROUP BY a.id ORDER BY a.id',
      ),
      'eligibleBalance': await db.eligibleBalance(),
      'transactions': await db.history(limit: 100),
      'installments': await db.rows(
        'SELECT * FROM installments ORDER BY number',
      ),
    };
    await File('${folder.path}/paisaro-qa-expected.json')
        .writeAsString(const JsonEncoder.withIndent('  ').convert(report));
  });
}
