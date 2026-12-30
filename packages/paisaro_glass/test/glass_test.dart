import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

void main() {
  for (final skin in GlassSkin.values) {
    for (final width in [320.0, 412.0]) {
      testWidgets('composer ${skin.name} width $width', (tester) async {
        tester.view.physicalSize = Size(width, 892);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        int saves = 0;
        var category = '';
        void ignoreTap() {}
        await tester.pumpWidget(MaterialApp(
            home: MediaQuery(
                data: MediaQueryData(
                    size: Size(width, 892),
                    textScaler: TextScaler.linear(width == 320 ? 2 : 1)),
                child: GlassScope(
                    skin: skin,
                    child: Scaffold(
                        body: GlassComposer(
                      title: 'Add transaction',
                      closeLabel: 'Close',
                      resetLabel: 'Reset',
                      onClose: ignoreTap,
                      onReset: ignoreTap,
                      onEditAmount: ignoreTap,
                      modes: GlassModes(
                          labels: const ['Expense', 'Income', 'Transfer'],
                          active: 0,
                          onSelect: (_) {}),
                      amountLabel: 'Amount in INR',
                      amount: const GlassAmount(
                          whole: '450', fraction: '.00', spoken: '450 rupees'),
                      mainPanel: GlassCategories(
                          title: 'Category',
                          viewAll: 'View all',
                          selectedId: '1',
                          onSelect: (v) => category = v,
                          onViewAll: ignoreTap,
                          items: const [
                            GlassCategory('1', 'Food', GlassSymbol.food),
                            GlassCategory('2', 'Travel', GlassSymbol.travel),
                            GlassCategory(
                                '3', 'Shopping', GlassSymbol.shopping),
                            GlassCategory('4', 'Bills', GlassSymbol.bills),
                            GlassCategory(
                                '5', 'Groceries', GlassSymbol.groceries)
                          ]),
                      details: GlassGroup(composer: true, children: [
                        GlassCell(
                            title: 'Paid from',
                            icon: 'g9ae5c2526',
                            value: 'HDFC Bank',
                            compact: true,
                            onTap: ignoreTap),
                        GlassCell(
                            title: 'Date',
                            icon: 'g6268583ae',
                            value: 'Today',
                            compact: true,
                            onTap: ignoreTap),
                        GlassCell(
                            title: 'Time',
                            icon: 'gb8c6c2899',
                            value: '9:41 AM',
                            compact: true,
                            onTap: ignoreTap),
                        GlassCell(
                            title: 'Note',
                            icon: 'g85f05d1a0',
                            value: 'Add note',
                            compact: true,
                            onTap: ignoreTap),
                      ]),
                      action: GlassAction(
                          text: 'Save expense',
                          onPressed: () {
                            saves++;
                          },
                          leading: const GlassGlyph('g34fcf2b4f')),
                    ))))));
        await tester.pumpAndSettle();
        final pick = find.byKey(const ValueKey('2'));
        await tester.scrollUntilVisible(pick, 120,
            scrollable: find.byType(Scrollable).first);
        await tester.ensureVisible(pick);
        await tester.tap(pick);
        expect(category, '2');
        final save = find.text('Save expense');
        await tester.scrollUntilVisible(save, 120,
            scrollable: find.byType(Scrollable).first);
        await tester.ensureVisible(save);
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(saves, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }
  testWidgets('digit through controlled keypad', (tester) async {
    var value = -1;
    await tester.pumpWidget(MaterialApp(
        home: GlassScope(
            skin: GlassSkin.cobalt,
            child: Scaffold(
                body: GlassKeypad(
                    onDigit: (v) => value = v,
                    onDecimal: () {},
                    onDelete: () {},
                    deleteLabel: 'Delete',
                    decimalLabel: 'Decimal')))));
    await tester.tap(find.text('0'));
    expect(value, 0);
  });
}
