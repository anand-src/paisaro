import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/loans.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/money.dart';
import 'package:paisaro/l10n/app_localizations.dart';

Future<void> settleDb(WidgetTester tester, Ledger db) async {
  await tester.pump();
  await tester.runAsync(() => db.rows('SELECT 1'));
  await tester.pumpAndSettle();
}

void main() {
  for (final width in [320.0, 360.0, 411.0, 600.0]) {
    for (final dark in [false, true]) {
      testWidgets(
        'loan history and editable EMI $width dark=$dark 2x with keyboard',
        (tester) async {
          tester.view.physicalSize = Size(width, 850);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetViewInsets);
          final db = Ledger(NativeDatabase.memory());
          addTearDown(db.close);
          await db.account(
            'A very long bank account name used only for layout verification',
            100000000000,
          );
          const name =
              'A very long personal loan name used only for layout verification';
          await db.createLoan(
            name,
            'A long lender name for accessibility',
            1,
            100000000000,
            1200,
            24,
            DateTime(2026, 1),
            31,
            true,
            'Fixture only',
          );
          await tester.pumpWidget(
            MaterialApp(
              theme: Brand.theme(dark ? Brightness.dark : Brightness.light),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(2),
                  disableAnimations: true,
                ),
                child: child!,
              ),
              home: LoansPage(db: db, money: rupees),
            ),
          );
          await settleDb(tester, db);
          await tester.tap(find.text(name));
          await settleDb(tester, db);
          expect(tester.takeException(), isNull);
          final edit = find.widgetWithText(
            OutlinedButton,
            'Edit scheduled EMI',
          );
          await tester.scrollUntilVisible(
            edit.hitTestable(),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(edit);
          await settleDb(tester, db);
          final input = find.byKey(const ValueKey('scheduled-emi-input'));
          expect(input, findsOneWidget);
          tester.view.viewInsets = const FakeViewPadding(bottom: 300);
          await tester.enterText(input, '0');
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
                .onPressed,
            isNull,
          );
          await tester.enterText(input, '90000000.50');
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final save = find.widgetWithText(FilledButton, 'Save');
          await tester.ensureVisible(save);
          final dynamic action = tester.widget<FilledButton>(save).onPressed;
          await tester.runAsync(() async {
            await action();
          });
          await settleDb(tester, db);
          expect(
            (await db.rows('SELECT COUNT(*) n FROM events')).single['n'],
            1,
          );
          tester.view.resetViewInsets();
          await tester.scrollUntilVisible(
            edit.hitTestable(),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(edit);
          await settleDb(tester, db);
          expect(
            tester
                .widget<TextField>(
                  find.byKey(const ValueKey('scheduled-emi-input')),
                )
                .controller!
                .text,
            '90000000.50',
          );
          await tester.tap(find.text('Cancel'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
