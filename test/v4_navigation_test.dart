import 'dart:ui' show SemanticsAction;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/navigation.dart';

void main() {
  for (final opaque in [false, true]) {
    testWidgets(
      'glass navigation opaque=$opaque targets, semantics and actions',
      (tester) async {
        // Load the production font, not an unused design-source font.
        final fonts = FontLoader('Inter')
          ..addFont(rootBundle.load('assets/fonts/Inter.ttf'));
        await fonts.load();
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var selected = -1;
        var added = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: Brand.theme(Brightness.light),
            home: Scaffold(
              bottomNavigationBar: GlassNavigation(
                index: 0,
                titles: const ['Home', 'Transactions', 'Accounts', 'More'],
                icons: const [
                  Icons.home_outlined,
                  Icons.receipt_long_outlined,
                  Icons.wallet_outlined,
                  Icons.grid_view_outlined,
                ],
                onSelect: (i) => selected = i,
                onAdd: () => added++,
                addLabel: 'Add transaction',
                opaque: opaque,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byType(BackdropFilter),
          opaque ? findsNothing : findsOneWidget,
        );
        final handle = tester.ensureSemantics();
        final label = tester.widget<Text>(find.text('Transactions'));
        final painter = TextPainter(
          text: TextSpan(
            text: label.data,
            style: label.style!.copyWith(fontFamily: 'Inter'),
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: tester.getSize(find.text('Transactions')).width);
        expect(
          painter.computeLineMetrics().length,
          1,
          reason: 'Normal-scale navigation must not split Transactions',
        );
        painter.dispose();
        expect(
          tester
              .getSemantics(find.bySemanticsLabel('Accounts'))
              .getSemanticsData()
              .hasAction(SemanticsAction.tap),
          isTrue,
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await tester.tap(find.text('Accounts'));
        expect(selected, 2);
        await tester.tap(find.byTooltip('Add transaction'));
        expect(added, 1);
        handle.dispose();
        expect(tester.takeException(), isNull);
      },
    );
  }
}
