import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/flows.dart';
import 'package:paisaro/core/money.dart';
import 'package:paisaro/l10n/app_localizations.dart';

void main() {
  for (final locale in ['en', 'hi']) {
    testWidgets(
      'credit manager $locale 320/2x preserves 150% over-limit value',
      (tester) async {
        tester.view.physicalSize = const Size(320, 850);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(
          MaterialApp(
            theme: Brand.theme(Brightness.dark),
            locale: Locale(locale),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(
              body: AccountManager(
                row: const {
                  'id': 1,
                  'name':
                      'Long credit card name with a large outstanding balance',
                  'kind': 'Credit',
                  'balance': -15000000000,
                  'archived': 0,
                  'included': 0,
                  'preferred': 0,
                  'icon': 2,
                  'color': 0,
                  'bank_id': null,
                },
                card: const {
                  'credit_limit': 10000000000,
                  'cycle': 1,
                  'due': 15,
                },
                hasEntries: true,
                linkedBank: null,
                linkedCount: 0,
                hidden: false,
                money: rupees,
                accountType: (_) => 'Credit card',
                onSave: (_, _, _, _, _, _) async => null,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        // Over-limit available credit is preserved (limit + negative balance).
        expect(find.textContaining('₹5,00,00,000'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
