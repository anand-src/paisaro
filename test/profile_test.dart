import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/profile.dart';
import 'package:paisaro/core/backup.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'local editable profile persists and round trips without affecting finances',
    (tester) async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Fixture', 10000);
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: Brand.theme(Brightness.dark),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: ProfilePage(db: db),
        ),
      );
      for (
        var i = 0;
        i < 30 && find.byType(TextFormField).evaluate().isEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      expect(find.byType(TextFormField), findsNWidgets(2));
      await tester.enterText(find.byType(TextFormField).at(0), 'Ananya');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'ananya@example.in',
      );
      final save = find.widgetWithText(FilledButton, 'Save');
      await tester.scrollUntilVisible(
        save,
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(save);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        (await db.rows("SELECT value FROM settings WHERE key='profile_name'"))
            .single['value'],
        'Ananya',
      );
      expect(
        (await db.rows('SELECT SUM(delta) n FROM entries')).single['n'],
        10000,
      );
      final data = await tester.runAsync(
        () async => decodeBackup(await encodeBackup(await snapshot(db))),
      );
      final restored = Ledger(NativeDatabase.memory());
      addTearDown(restored.close);
      await tester.runAsync(() => restoreSnapshot(restored, data!));
      expect(
        (await restored.rows(
          "SELECT value FROM settings WHERE key='profile_email'",
        )).single['value'],
        'ananya@example.in',
      );
    },
  );
}
