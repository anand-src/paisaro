import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/daily_feed.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/profile.dart';
import 'package:paisaro/core/backup.dart';
import 'package:paisaro/core/backup_io.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/l10n/app_localizations.dart';
import 'package:paisaro/main.dart';

Widget host(Widget child) => MaterialApp(
  theme: Brand.theme(Brightness.light),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: child,
);

void main() {
  for (final mode in ['cancel', 'image']) {
    testWidgets(
      'profile $mode creates editable zero-balance starter accounts',
      (tester) async {
        final db = Ledger(NativeDatabase.memory());
        addTearDown(db.close);
        var completed = 0;
        // A small local PNG; production uses the same bounded decoder.
        final recorder = ui.PictureRecorder();
        ui.Canvas(recorder)
            .drawColor(const Color(0xFF00AA00), ui.BlendMode.src);
        final picture = recorder.endRecording();
        final image = await tester.runAsync(() async {
          final bitmap = await picture.toImage(8, 8);
          final png = await bitmap.toByteData(format: ui.ImageByteFormat.png);
          bitmap.dispose();
          return png!.buffer.asUint8List();
        });
        picture.dispose();
        await tester.pumpWidget(
          host(
            ProfilePage(
              db: db,
              onContinue: () async {
                completed++;
              },
              pickPhoto: () async => mode == 'cancel' ? null : image,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final button = find.widgetWithText(FilledButton, 'Save');
        expect(tester.widget<FilledButton>(button).onPressed, isNull);
        await tester.enterText(find.byType(TextFormField), '   ');
        await tester.pump();
        expect(tester.widget<FilledButton>(button).onPressed, isNull);
        await tester.enterText(find.byType(TextFormField), '  Ananya  ');
        await tester.pump();
        await tester.ensureVisible(find.text('Choose profile picture'));
        await tester.tap(find.text('Choose profile picture'));
        // Image decoding and storage complete on real time, not the test clock.
        await tester.pump();
        for (
          var i = 0;
          i < 100 && find.byType(LinearProgressIndicator).evaluate().isNotEmpty;
          i++
        ) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump();
        }
        expect(find.byType(LinearProgressIndicator), findsNothing);
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<TextFormField>(find.byType(TextFormField))
              .controller!
              .text,
          '  Ananya  ',
        );
        await tester.showKeyboard(find.byType(TextFormField));
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pumpAndSettle();
        expect(completed, 1);
        final settings = {
          for (final row in await db.rows('SELECT * FROM settings'))
            row['key']: row['value'],
        };
        expect(settings['profile_name'], 'Ananya');
        expect(settings['welcome_completed'], 'true');
        expect(
          settings['profile_photo'],
          mode == 'cancel' ? isEmpty : isNotEmpty,
        );
        final starter = await db.rows(
          'SELECT name,kind FROM accounts ORDER BY id',
        );
        expect(starter.map((a) => a['name']).toList(), ['Bank', 'Cash']);
        expect(starter.map((a) => a['kind']).toList(), ['Bank', 'Cash']);
        expect(await db.rows('SELECT * FROM entries'), isEmpty);
        await db.post('expense', 125, 1, category: 1);
        expect(await db.eligibleBalance(), -125);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets(
    'shared Home/Accounts total updates exactly once for expense edit delete and restore',
    (tester) async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Savings fixture', 556800, kind: 'Savings');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [ledger.overrideWithValue(db)],
          child: const Paisaro(),
        ),
      );
      await tester.pumpAndSettle();
      final dynamic state = tester.state(find.byType(Book));
      final original = await snapshot(db);
      expect(state.total, 556800);
      await db.post('expense', 250000, 1, category: 1, note: 'Expense fixture');
      await state.load();
      await tester.pumpAndSettle();
      expect(state.total, 306800);
      expect(state.total, await db.eligibleBalance());
      // Phase 9G.1: hero only (no repeated account-row amount) — the total
      // must appear exactly once as a RichText amount.
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is RichText &&
              w.text.toPlainText().replaceAll(' ', '').contains('₹3,068.00'),
        ),
        findsOneWidget,
      );
      final event = (await db.history(kind: 'expense')).single;
      await db.post(
        'expense',
        200000,
        1,
        category: 1,
        note: 'Edited fixture',
        edit: event['id'] as int,
      );
      await state.load();
      await tester.pumpAndSettle();
      expect(state.total, 356800);
      expect(
        state.recent.any((dynamic row) => row['note'] == 'Edited fixture'),
        isTrue,
      );
      await db.remove(event['id'] as int);
      await state.load();
      await tester.pumpAndSettle();
      expect(state.total, 556800);
      expect(state.recent, isEmpty);
      await db.post('expense', 250000, 1, category: 1);
      await tester.runAsync(() => restoreVerifiedBackup(db, original));
      await state.load();
      await tester.pumpAndSettle();
      expect(state.total, 556800);
      expect(state.recent, isEmpty);
      await tester.tap(find.text('Accounts'));
      await tester.pumpAndSettle();
      expect(find.textContaining('₹5,568.00'), findsWidgets);
      expect(find.text('Spending overview'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'daily feed starts at Yesterday when Today is empty and pages tied timestamps without duplicates',
    (tester) async {
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account('Fixture', 100000);
      final now = DateTime.now();
      final yesterday = DateTime(now.year, now.month, now.day - 1, 12);
      for (var i = 0; i < 65; i++) {
        await db.post(
          'expense',
          1,
          1,
          category: 1,
          note: 'Item $i',
          date: yesterday,
        );
      }
      final initial = await db.history(limit: 31);
      final all = await db.history(limit: 100);
      final second = await db.history(limit: 30, offset: 30);
      expect(
        second.map((r) => r['id']),
        all.skip(30).take(30).map((r) => r['id']),
      );
      await tester.pumpWidget(
        host(
          DailyHomeFeed(
            db: db,
            revision: 1,
            initial: initial,
            header: const SizedBox(height: 20),
            onViewAll: () {},
            row: (row) =>
                SizedBox(height: 70, child: Text(row['note'] as String)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Today'), findsNothing);
      expect(find.text('No transactions today'), findsNothing);
      expect(find.text('Yesterday'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Item 0'), 400, maxScrolls: 30);
      await tester.pumpAndSettle();
      expect(find.text('Item 0'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
