import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/money.dart';
import 'package:paisaro/main.dart';

/// Privacy: with amounts hidden, no amount text may survive in the semantics
/// tree that a screen reader would announce.
void main() {
  testWidgets('hidden amounts leave no money in the semantics tree', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank fixture', 123456789);
    await db.post('expense', 25000, 1, category: 1, note: 'Fixture expense');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [ledger.overrideWithValue(db)],
        child: const Paisaro(),
      ),
    );
    await tester.pumpAndSettle();
    // Phase 9G.1: single-account Home shows the total only in the hero
    // RichText (its semantics label merges into the tap target).
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is RichText &&
            w.text
                .toPlainText()
                .replaceAll(' ', '')
                .contains(rupees(123456789 - 25000)),
      ),
      findsWidgets,
    );

    final dynamic state = tester.state(find.byType(Book));
    await state.pref('hidden', 'true');
    await tester.pumpAndSettle();
    expect(find.text(rupees(123456789 - 25000)), findsNothing);

    final labels = <String>[];
    void walk(SemanticsNode node) {
      final data = node.getSemanticsData();
      labels.addAll([
        data.label,
        data.value,
        data.hint,
        data.tooltip,
        data.increasedValue,
        data.decreasedValue,
      ]);
      node.visitChildren((child) {
        walk(child);
        return true;
      });
    }

    var root = tester.getSemantics(find.byType(Book));
    while (root.parent != null) {
      root = root.parent!;
    }
    walk(root);
    final leaks = labels
        .where((t) => t.contains('₹') || t.contains('1,234'))
        .toList();
    expect(leaks, isEmpty, reason: 'hidden amounts leaked: $leaks');
    handle.dispose();
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
