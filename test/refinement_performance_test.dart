import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/main.dart';

class ReadCounter extends QueryInterceptor {
  int reads = 0;
  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    reads++;
    return executor.runSelect(statement, args);
  }
}

void main() {
  testWidgets(
    'measure read amplification during warm tab navigation and history query',
    (tester) async {
      tester.view.physicalSize = const Size(390, 950);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final counter = ReadCounter();
      final db = Ledger(NativeDatabase.memory().interceptWith(counter));
      addTearDown(db.close);
      await db.account('Bank', 10000000);
      await db.account('Cash', 100000, kind: 'Cash');
      for (var i = 0; i < 60; i++) {
        await db.post(
          i % 3 == 0 ? 'income' : 'expense',
          100 + i,
          1,
          category: i % 3 == 0 ? 14 : 1,
          note: 'Record $i',
        );
      }
      counter.reads = 0;
      final watch = Stopwatch()..start();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [ledger.overrideWithValue(db)],
          child: const Paisaro(),
        ),
      );
      await tester.pumpAndSettle();
      final startup = counter.reads;
      // Warm each destination before counting repeated switching.
      for (final label in ['Accounts', 'Reports', 'Search', 'Home']) {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }
      counter.reads = 0;
      for (var i = 0; i < 3; i++) {
        for (final label in ['Accounts', 'Reports', 'Search', 'Home']) {
          await tester.tap(find.text(label).last);
          await tester.pumpAndSettle();
        }
      }
      final navigation = counter.reads;
      await tester.tap(find.text('Search').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('View all').last);
      await tester.pumpAndSettle();
      counter.reads = 0;
      final fields = find.byType(TextField);
      await tester.enterText(fields.first, 'Record 1');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      final queryReads = counter.reads;
      expect(
        navigation,
        0,
        reason: 'Warm tab switches must not issue SQL reads.',
      );
      expect(
        queryReads,
        1,
        reason: 'History search must not reload unrelated modules.',
      );
      watch.stop();
      final result = {
        'startup_selects': startup,
        'warm_12_tab_switch_selects': navigation,
        'history_query_selects': queryReads,
        'test_wall_ms': watch.elapsedMilliseconds,
        'note': 'Widget-test SQL counts; wall time is not native FPS or device latency.',
      };
      final target = Platform.environment['PAISARO_MEASURE_PATH'];
      if (target != null) {
        File(
          target,
        ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(result));
      }
      // ignore: avoid_print
      print(jsonEncode(result));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}
