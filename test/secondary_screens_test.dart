import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/alerts.dart';
import 'package:paisaro/app/budgets.dart';
import 'package:paisaro/app/data_tools.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/groups.dart';
import 'package:paisaro/app/lending.dart';
import 'package:paisaro/app/loans.dart';
import 'package:paisaro/app/reports.dart';
import 'package:paisaro/app/settings.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/money.dart';
import 'package:paisaro/l10n/app_localizations.dart';

void main() {
  for (final width in [320, 480]) {
    for (final locale in ['en', 'hi']) {
      for (final dark in [false, true]) {
        testWidgets('secondary screens $width $locale dark=$dark at 1.5x', (
          tester,
        ) async {
          tester.view.physicalSize = Size(width.toDouble(), 850);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 1.5;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final db = Ledger(NativeDatabase.memory());
          addTearDown(db.close);
          await db.account('Everyday', 10000000);
          await db.post('expense', 12345, 1, category: 1);
          await db.setBudget(1, DateTime.now(), 20000, true);
          await db.createIou('Test borrower', 10000, 1, true, DateTime.now());
          await db.createLoan(
            'Test loan',
            'Test lender',
            1,
            120000,
            1000,
            12,
            DateTime.now(),
            1,
            true,
            '',
          );
          final accounts = await db.rows('SELECT * FROM accounts');
          String category(String value) => value;
          Future<void> changed() async {}
          final pages = <Widget>[
            Budgets(db: db, category: category, money: rupees),
            LendingPage(db: db, money: rupees),
            LoansPage(db: db, money: rupees),
            GroupsPage(
              db: db,
              labels: false,
              hidden: false,
              category: category,
            ),
            GroupsPage(db: db, labels: true, hidden: false, category: category),
            Reports(
              db: db,
              accounts: accounts,
              category: category,
              money: rupees,
            ),
            AlertsPage(
              db: db,
              money: rupees,
              category: category,
              onChanged: changed,
            ),
            BackupPage(db: db, onChanged: changed),
            CsvPage(db: db, onChanged: changed),
            DataHealthPage(db: db),
            SettingsPage(
              db: db,
              accounts: accounts,
              hidden: false,
              money: rupees,
              category: category,
              onChanged: changed,
            ),
          ];
          for (final page in pages) {
            await tester.pumpWidget(
              ProviderScope(
                child: MaterialApp(
                  key: UniqueKey(),
                  theme: Brand.theme(dark ? Brightness.dark : Brightness.light),
                  locale: Locale(locale),
                  supportedLocales: AppLocalizations.supportedLocales,
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  home: page,
                ),
              ),
            );
            await tester.pumpAndSettle();
            final exception = tester.takeException();
            if (exception is FlutterError) {
              debugPrint(exception.toStringDeep());
            }
            expect(exception, isNull, reason: '${page.runtimeType}');
            if (page is LendingPage || page is LoansPage) {
              final title = find.text(
                page is LendingPage ? 'Test borrower' : 'Test loan',
              );
              await tester.ensureVisible(title);
              await tester.tap(title);
              await tester.pumpAndSettle();
              expect(
                tester.takeException(),
                isNull,
                reason: '${page.runtimeType} expanded',
              );
            }
          }
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
        });
      }
    }
  }
}
