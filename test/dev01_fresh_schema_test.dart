import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/finance_insights.dart';

/// Scaffolding for DEV-01: compare a freshly created database with one
/// migrated from the real v11 fixture, then run Home's bootstrap queries.
void main() {
  test('fresh creation and v11 migration produce the same schema', () async {
    final fresh = Ledger(NativeDatabase.memory());
    addTearDown(fresh.close);
    final dir = await Directory.systemTemp.createTemp('paisaro-dev01-');
    addTearDown(() => dir.delete(recursive: true));
    final sql = await File('test/fixtures/ledger_v11.sql').readAsString();
    final migrated = Ledger(
      NativeDatabase(
        File('${dir.path}/ledger.sqlite'),
        setup: (raw) {
          raw.execute(sql);
        },
      ),
    );
    addTearDown(migrated.close);

    Future<Map<String, List<String>>> schema(Ledger db) async {
      final tables = (await db.rows(
        "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' AND name NOT LIKE 'android_%' ORDER BY name",
      )).map((r) => r['name'] as String).toList();
      final out = <String, List<String>>{};
      for (final t in tables) {
        final cols = await db.rows('PRAGMA table_info($t)');
        out[t] = cols
            .map(
              (c) =>
                  '${c['name']}|${c['type']}|${c['notnull']}|${c['dflt_value']}|${c['pk']}',
            )
            .toList();
      }
      return out;
    }

    final freshSchema = await schema(fresh);
    final migratedSchema = await schema(migrated);
    expect(
      freshSchema.keys.toSet(),
      migratedSchema.keys.toSet(),
      reason: 'same tables',
    );
    for (final t in freshSchema.keys) {
      expect(freshSchema[t], migratedSchema[t], reason: 'columns of $t');
    }

    // Home bootstrap (lib/main.dart load()) against the fresh database.
    final now = DateTime.now();
    await fresh.rows('SELECT * FROM labels ORDER BY name');
    await fresh.transaction<(List<Map<String, dynamic>>, int, (int, int))>(
      () async {
        final rows = await fresh.accountBalances(now);
        final total = await fresh.eligibleBalance(now);
        final flow = await fresh.monthlyCashFlow(now);
        return (rows, total, flow);
      },
    );
    await fresh.history(limit: 31);
    await fresh.rows('SELECT * FROM categories ORDER BY id');
    await fresh.rows(
      "SELECT key,CASE WHEN key='profile_photo' THEN '' ELSE value END value FROM settings",
    );
    await fresh.rows('SELECT COUNT(*) n FROM alerts WHERE active=1 AND seen=0');
    await fresh.rows('SELECT account,credit_limit FROM cards');
    await fresh.rows('PRAGMA foreign_key_check');
    expect(
      (await fresh.rows('PRAGMA integrity_check')).single.values.single,
      'ok',
    );
  });

  test('fresh database seed is usable and empty by design', () async {
    final fresh = Ledger(NativeDatabase.memory());
    addTearDown(fresh.close);
    final now = DateTime.now();
    expect(await fresh.accountBalances(now), isEmpty);
    expect(await fresh.eligibleBalance(now), 0);
    expect(await fresh.history(limit: 31), isEmpty);
    expect(await fresh.rows('SELECT * FROM categories'), hasLength(20));
    expect(await fresh.rows('SELECT * FROM accounts'), isEmpty);
  });
}
