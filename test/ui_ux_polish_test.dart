import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/core/database.dart';

import 'search_update_test.dart' as discovery;

void main() {
  testWidgets('quick action exposes one actionable accessibility label', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var tapped = false;
    await tester.pumpWidget(
      discovery.host(
        QuickAction(
          icon: Icons.savings_outlined,
          label: 'Budgets',
          onTap: () => tapped = true,
        ),
      ),
    );
    final node = tester.getSemantics(find.byType(QuickAction));
    expect(node.label, 'Budgets');
    node.owner!.performAction(node.id, SemanticsAction.tap);
    expect(tapped, isTrue);
    semantics.dispose();
  });

  testWidgets('large signed net and result amounts remain inside the viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Checking', 0);
    await db.post('income', 123456789, 1, category: 14);
    await tester.pumpWidget(discovery.host(discovery.page(db)));
    await tester.pumpAndSettle();
    final value = find.text('+\u20b912,34,567.89');
    expect(value, findsNWidgets(2));
    for (final match in value.evaluate()) {
      final rect = tester.getRect(find.byWidget(match.widget));
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(tester.view.physicalSize.width / tester.view.devicePixelRatio));
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
