import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/labels.dart';
import 'package:paisaro/app/lending.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/money.dart';
import 'package:paisaro/l10n/app_localizations.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

void main() {
  group('unselected segmented labels stay readable in Light', () {
    Future<Ledger> ledger(WidgetTester tester) async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('UPI', 1000000, kind: 'UPI');
      return db;
    }

    Widget host(Widget child) => MaterialApp(
      theme: Brand.theme(Brightness.light, skin: GlassSkin.ruby),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: GlassScope(
        skin: GlassSkin.ruby,
        brightness: Brightness.light,
        child: child,
      ),
    );

    testWidgets('Labels unselected List view uses muted ink', (tester) async {
      final db = await ledger(tester);
      await tester.pumpWidget(
        host(LabelsPage(db: db, hidden: false, category: (v) => v)),
      );
      await tester.pumpAndSettle();
      final list = tester.widget<Text>(find.text('List view'));
      expect(list.style?.color, const Color(0x991c1822));
      final grid = tester.widget<Text>(find.text('Grid view'));
      expect(grid.style?.color, Colors.white);
    });

    testWidgets('Lending unselected filters use muted ink', (tester) async {
      final db = await ledger(tester);
      await tester.pumpWidget(host(LendingPage(db: db, money: rupees)));
      await tester.pumpAndSettle();
      final lent = tester.widget<Text>(find.text('Money lent'));
      expect(lent.style?.color, const Color(0x991c1822));
      final all = tester.widget<Text>(find.text('All'));
      expect(all.style?.color, Colors.white);
    });
  });
}
