import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/flows.dart';
import 'package:paisaro/l10n/app_localizations.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

void main() {
  for (final locale in ['en', 'hi']) {
    for (final dark in [false, true]) {
      testWidgets(
        'details $locale dark=$dark at 320/2x keeps menu away from amount',
        (tester) async {
          tester.view.physicalSize = const Size(320, 850);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await tester.pumpWidget(
            MaterialApp(
              theme: Brand.theme(dark ? Brightness.dark : Brightness.light),
              locale: Locale(locale),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: Scaffold(
                body: TransactionDetailsSheet(
                  row: {
                    'kind': 'expense',
                    'stamp': DateTime.now().millisecondsSinceEpoch,
                    'account':
                        'Account with a very long name that must wrap fully',
                    'title': 'Food & Dining',
                    'note': List.filled(50, 'Long note').join(' '),
                  },
                  amount: '₹1,23,45,678.90',
                  labels: List.generate(
                    5,
                    (i) => {'name': 'Long label $i', 'color': i},
                  ),
                  category: (s) => s,
                  eventType: (_) => locale == 'en' ? 'Expense' : 'खर्च',
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final menu = find.byIcon(Icons.more_horiz);
          final amount = find.byType(GlassAmount);
          expect(
            tester.getRect(menu).overlaps(tester.getRect(amount)),
            isFalse,
          );
          await tester.tap(menu);
          await tester.pumpAndSettle();
          final l10n = AppLocalizations.of(
            tester.element(find.byType(TransactionDetailsSheet)),
          );
          expect(find.text(l10n.edit), findsWidgets);
          expect(find.text(l10n.duplicate), findsOneWidget);
          expect(find.text(l10n.deleteTransaction), findsWidgets);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
