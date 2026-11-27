import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/main.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final opaque in [false, true]) {
    testWidgets('native frame timings: ${opaque ? 'opaque' : 'glass'}', (
      tester,
    ) async {
      final db = Ledger(NativeDatabase.memory());
      await db.account('Benchmark bank', 100000000);
      await db.account('Benchmark cash', 50000, kind: 'Cash');
      await db.setting('opaque_navigation', opaque.toString());
      await db.setting('theme', 'light');
      final stamp = DateTime.now().millisecondsSinceEpoch;
      await db.customStatement(
        '''WITH RECURSIVE seq(n) AS (
        VALUES(1) UNION ALL SELECT n+1 FROM seq WHERE n<1000
        ) INSERT INTO events(kind,amount,source,category,note,stamp)
        SELECT 'expense',100+n,1,1,'Benchmark '||n,?-n*1000 FROM seq''',
        [stamp],
      );
      await db.customStatement(
        'INSERT INTO entries(event,account,delta) SELECT id,1,-amount FROM events WHERE kind=\'expense\'',
      );
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [ledger.overrideWithValue(db)],
          child: const Paisaro(),
        ),
      );
      await tester.pumpAndSettle();
      await binding.watchPerformance(() async {
        for (var i = 0; i < 6; i++) {
          await tester.tap(find.text('Transactions').last);
          await tester.pumpAndSettle();
          await tester.fling(
            find.byKey(const PageStorageKey('transactions')),
            const Offset(0, -450),
            1000,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Accounts').last);
          await tester.pumpAndSettle();
          await tester.fling(find.byType(PageView), const Offset(-300, 0), 700);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Home').last);
          await tester.pumpAndSettle();
        }
      }, reportKey: opaque ? 'opaque' : 'glass');
      await tester.pumpWidget(const SizedBox.shrink());
      await db.close();
    });
  }
}
