import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';

void main() {
  test(
    'measure ledger queries on disposable 1k/10k/50k datasets',
    // The 50k dataset needs about 12 s alone; a parallel full-suite run can
    // exceed the default 30 s without any assertion failing.
    timeout: const Timeout(Duration(minutes: 2)),
    () async {
    final results = <Map<String, Object>>[];
    for (final count in [1000, 10000, 50000]) {
      final db = Ledger(NativeDatabase.memory());
      await db.account('Benchmark', 100000000);
      final now = DateTime.now();
      final stamp = DateTime(now.year, now.month, 1).millisecondsSinceEpoch;
      final seed = Stopwatch()..start();
      await db.transaction(() async {
        await db.customStatement(
          '''
          WITH RECURSIVE seq(n) AS (
            VALUES(1) UNION ALL SELECT n+1 FROM seq WHERE n<?
          ) INSERT INTO events(kind,amount,source,category,note,stamp)
          SELECT 'expense',100+n%10000,1,1,'Benchmark '||n,?+n*1000 FROM seq
        ''',
          [count, stamp],
        );
        await db.customStatement('''
          INSERT INTO entries(event,account,delta)
          SELECT id,1,-amount FROM events WHERE kind='expense'
        ''');
      });
      seed.stop();
      final timings = <String, double>{};
      Future<void> measure(String name, Future<Object?> Function() work) async {
        await work(); // warm-up, not included
        final samples = <int>[];
        for (var i = 0; i < 100; i++) {
          final watch = Stopwatch()..start();
          await work();
          watch.stop();
          samples.add(watch.elapsedMicroseconds);
        }
        samples.sort();
        timings['${name}_median_ms'] = samples[49] / 1000;
        timings['${name}_p90_ms'] = samples[89] / 1000;
        timings['${name}_p95_ms'] = samples[94] / 1000;
        timings['${name}_max_ms'] = samples.last / 1000;
      }

      await measure('history30', () => db.history(limit: 30));
      await measure('account30', () => db.history(account: 1, limit: 30));
      await measure(
        'search30',
        () => db.history(query: 'Benchmark 99', limit: 30),
      );
      await measure('spending', () => db.spending(now));
      expect((await db.history(limit: 30)).length, 30);
      expect((await db.spending(now)).single['spent'], greaterThan(0));
      results.add({
        'transactions': count,
        'seed_ms': seed.elapsedMilliseconds,
        'spending_plan': await db.query(
          "EXPLAIN QUERY PLAN SELECT c.id,c.name,c.color,SUM(e.amount) spent FROM events e JOIN categories c ON e.category=c.id WHERE e.kind='expense' AND e.stamp>=? AND e.stamp<? GROUP BY c.id ORDER BY spent DESC,c.id",
          [
            DateTime(now.year, now.month).millisecondsSinceEpoch,
            DateTime(now.year, now.month + 1).millisecondsSinceEpoch,
          ],
        ),
        ...timings,
      });
      await db.close();
    }
    final output = File('docs/performance.json');
    await output.parent.create(recursive: true);
    await output.writeAsString(
      const JsonEncoder.withIndent('  ').convert({
        'environment':
            'Windows Flutter test, in-memory SQLite, warm queries, 100 samples',
        'measured_at': DateTime.now().toIso8601String(),
        'scope':
            'SQL timings only; not native scrolling FPS or disk performance',
        'results': results,
      }),
    );
  });
}
