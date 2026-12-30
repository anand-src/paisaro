import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/flows.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/l10n/app_localizations.dart';

void main() {
  for (final width in [320, 360, 393, 411, 480, 600]) {
    for (final locale in ['en', 'hi']) {
      for (final dark in [false, true]) {
        testWidgets('sheet keyboard $width $locale dark=$dark at 2x', (
          tester,
        ) async {
          tester.view.physicalSize = Size(width.toDouble(), 850);
          tester.view.devicePixelRatio = 1;
          tester.view.viewInsets = const FakeViewPadding(bottom: 280);
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetViewInsets);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final db = Ledger(NativeDatabase.memory());
          addTearDown(db.close);
          await db.account('Everyday', 10000);
          final accounts = await db.rows('SELECT * FROM accounts');
          final categories = await db.rows('SELECT * FROM categories');
          for (final sheet in <Widget>[
            AccountComposer(db: db, accounts: accounts),
            TransactionComposer(
              db: db,
              accounts: accounts,
              categories: categories,
              labels: const [],
              category: (name) => name,
            ),
          ]) {
            await tester.pumpWidget(
              MaterialApp(
                key: UniqueKey(),
                theme: Brand.theme(dark ? Brightness.dark : Brightness.light),
                locale: Locale(locale),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                home: Builder(
                  builder: (context) => Scaffold(
                    body: FilledButton(
                      onPressed: () => showPaisaroSheet<void>(
                        context: context,
                        builder: (_) => sheet,
                      ),
                      child: const Text('Open'),
                    ),
                  ),
                ),
              ),
            );
            await tester.tap(find.text('Open'));
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: '${sheet.runtimeType}',
            );
          }
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
        });
      }
    }
  }
}
