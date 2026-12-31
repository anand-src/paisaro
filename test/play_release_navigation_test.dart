import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/alerts.dart';
import 'package:paisaro/app/data_tools.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/groups.dart';
import 'package:paisaro/app/pin_panel.dart';
import 'package:paisaro/app/settings.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/l10n/app_localizations.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

void main() {
  for (final light in [true, false]) {
    testWidgets(
      'Settings round trips, PIN mismatch and backup routes light=$light',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final db = Ledger(NativeDatabase.memory());
        addTearDown(db.close);
        await db.account('Daily', 12500, preferred: true);
        await db.setting('profile_name', 'Maya');
        final brightness = light ? Brightness.light : Brightness.dark;
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: Brand.theme(brightness),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (_, child) => GlassScope(
                skin: GlassSkin.ruby,
                brightness: brightness,
                child: child!,
              ),
              home: SettingsPage(
                db: db,
                accounts: await db.accountBalances(DateTime.now()),
                hidden: false,
                money: (n) => n.toString(),
                category: (s) => s,
                onChanged: () async {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        Future<void> open(String text, Type page) async {
          final action = find.text(text);
          if (action.hitTestable().evaluate().isEmpty) {
            await tester.scrollUntilVisible(
              action.hitTestable(),
              120,
              scrollable: find.byType(Scrollable).first,
            );
          }
          await tester.tap(action.hitTestable().first);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: text);
          expect(find.byType(page), findsOneWidget, reason: text);
        }

        Future<void> back() async {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }

        await tester.tap(find.text('Maya'));
        await tester.pumpAndSettle();
        await open('Language', LanguagePage);
        await back();
        await back();
        await open('Reminders', AlertsPage);
        await back();
        await open('App lock', LockSettingsPage);
        await open('Set PIN', PinSetupPage);
        await tester.enterText(find.byType(TextField), '1234');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        expect(find.text('Confirm PIN'), findsOneWidget);
        await tester.enterText(find.byType(TextField), '4321');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(find.text('PINs do not match'), findsOneWidget);
        await back();
        await back();
        await open('Data management', DataManagementPage);
        await open('Categories', GroupsPage);
        await back();
        await open('Labels', GroupsPage);
        await back();
        await open('Backup & restore', BackupPage);
        await open('Export backup', ExportBackupPage);
        await back();
        await open('Restore from backup', RestoreBackupPage);
        await back();
        await back();
        await open('CSV import & export', CsvPage);
        await back();
        await open('Data health', DataHealthPage);
        await back();
        await open('Erase all data', EraseDataPage);
        await back();
        await back();
        await open('Privacy & terms', PrivacyTermsPage);
        await back();
        await open('About Paisaro', AboutPage);
        await back();
        await open('Erase all data', EraseDataPage);
        await back();
        expect(await db.eligibleBalance(), 12500);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
