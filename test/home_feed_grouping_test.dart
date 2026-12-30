import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/main.dart';

void main() {
  testWidgets('Home groups recent rows by local date with compact rows', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 100000);
    await db.setting('welcome_completed', 'true');
    final now = DateTime.now();
    await db.post('expense', 100, 1, category: 1, date: now);
    await db.post(
      'expense',
      250,
      1,
      category: 1,
      note: 'Second today',
      date: now.subtract(const Duration(minutes: 5)),
    );
    await db.post(
      'expense',
      300,
      1,
      category: 1,
      date: now.subtract(const Duration(days: 1)),
    );
    await db.post(
      'income',
      400,
      1,
      category: 14,
      date: DateTime(now.year - 1, 12, 19, 12),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [ledger.overrideWithValue(db)],
        child: const Paisaro(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);
    // The oldest group is built lazily below the fold; scroll it into view.
    await tester.scrollUntilVisible(
      find.textContaining('Dec 19'),
      300,
      scrollable: find
          .descendant(
            of: find.byKey(const PageStorageKey('home')),
            matching: find.byType(Scrollable),
          )
          .first,
      maxScrolls: 20,
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Dec 19'), findsOneWidget);
    // Same-day rows stay under one heading.
    expect(find.text('−₹1.00'), findsOneWidget);
    expect(find.text('−₹2.50'), findsOneWidget);
    expect(find.text('−₹3.00'), findsOneWidget);
    expect(find.text('+₹4.00'), findsOneWidget);
    // Reference rows carry category identity (title = category).
    expect(find.text('Food & Dining'), findsWidgets);
    expect(find.textContaining('Second today'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
