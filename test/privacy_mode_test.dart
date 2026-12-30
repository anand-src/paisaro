import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/main.dart';

void main() {
  testWidgets('hidden mode masks Data Health amounts and details', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.setting('hidden', 'true');
    await db.account('Bank', 12345678);
    // Two identical rows produce a Data Health duplicate with an amount.
    for (var i = 0; i < 2; i++) {
      await db.post(
        'expense',
        12345,
        1,
        category: 1,
        note: 'same note',
        date: DateTime(2026, 2, 3, 10),
      );
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [ledger.overrideWithValue(db)],
        child: const Paisaro(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('₹'), findsNothing, reason: 'Home is masked');
    await tester.tap(find.text('More').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Data management'));
    await tester.tap(find.text('Data management'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Data health'));
    await tester.tap(find.text('Data health'));
    await tester.pumpAndSettle();
    expect(find.textContaining('₹'), findsNothing);
    expect(find.textContaining('12345'), findsNothing);
    await tester.tap(find.textContaining('ID ').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('₹'), findsNothing);
    expect(find.textContaining('12345'), findsNothing);
    expect(find.textContaining('same note'), findsNothing);
  });
}
