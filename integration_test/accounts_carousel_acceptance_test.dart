import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:paisaro/app/accounts_carousel.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/main.dart';

/// Synthetic, in-memory ledgers on the disposable Android emulator only.
/// Never clears or seeds the production database. No performance claim: debug
/// acceptance verifies real device rendering, gestures, and selection scopes.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final dark in [false, true]) {
    testWidgets('Android Accounts acceptance dark=$dark', (tester) async {
      final folder = Directory(
        '${Directory.systemTemp.path}/accounts-carousel-evidence',
      );
      await folder.create(recursive: true);
      final capture = GlobalKey();
      Future<void> screenshot(String label) async {
        await tester.pump();
        final boundary =
            capture.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1.5);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File('${folder.path}/${dark ? 'dark' : 'light'}-$label.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        // flutter test removes its Android test package after completion, so
        // also return synthetic evidence through the host-captured test log.
        // ignore: avoid_print
        print(
          'ACCOUNTS_IMAGE=${dark ? 'dark' : 'light'}-$label.png:${base64Encode(bytes.buffer.asUint8List())}',
        );
        image.dispose();
      }

      for (final count in [0, 1, 3]) {
        final db = Ledger(NativeDatabase.memory());
        await db.setting('welcome_completed', 'true');
        await db.setting('theme', dark ? 'dark' : 'light');
        if (count > 0) {
          await db.account('Bank Account', 556800, lastFour: '1234');
          for (var i = 0; i < 14; i++) {
            await db.post(
              'expense',
              100 + i,
              1,
              category: 1,
              note: 'Bank history $i',
            );
          }
        }
        if (count > 1) {
          await db.account('Cash', 20000, kind: 'Cash');
          await db.post('income', 5000, 2, category: 14, note: 'Cash income');
          await db.account(
            'Very long account name for large negative rupee balance',
            0,
            kind: 'Wallet',
          );
          await db.post(
            'expense',
            98765432100,
            3,
            category: 1,
            note: 'Negative fixture',
          );
        }
        await tester.pumpWidget(
          RepaintBoundary(
            key: capture,
            child: ProviderScope(
              overrides: [ledger.overrideWithValue(db)],
              child: const Paisaro(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Accounts').last);
        await tester.pumpAndSettle();
        final dynamic state = tester.state(find.byType(Book));
        expect(state.selectedAccount, isNull);
        await screenshot('$count-all');
        final view = find.byType(PageView);
        if (count == 1) {
          await tester.tap(find.byKey(const ValueKey('account-page-1')));
          await tester.pumpAndSettle();
          expect(state.selectedAccount['id'], 1);
          await screenshot('one-bank');
          await tester.tap(find.byKey(const ValueKey('account-page-all')));
          await tester.pumpAndSettle();
          expect(state.selectedAccount, isNull);
        }
        if (count == 3) {
          final start = tester.getCenter(view);
          final cancelled = await tester.startGesture(start);
          await cancelled.moveBy(const Offset(-20, 0));
          await tester.pump(const Duration(milliseconds: 100));
          await cancelled.moveBy(const Offset(-40, 0));
          await tester.pump(const Duration(milliseconds: 300));
          await cancelled.up();
          await tester.pumpAndSettle();
          expect(state.selectedAccount, isNull);

          final drag = await tester.startGesture(start);
          await drag.moveBy(const Offset(-20, 0));
          await tester.pump(const Duration(milliseconds: 100));
          final half = tester.getSize(view).width * .9 / 2;
          for (var i = 0; i < 5; i++) {
            await drag.moveBy(Offset(-half / 5, 0));
            await tester.pump(const Duration(milliseconds: 100));
          }
          expect(state.selectedAccount, isNull);
          await screenshot('half-swipe');
          await drag.moveBy(const Offset(-70, 0));
          await drag.up();
          await tester.pumpAndSettle();
          expect(state.selectedAccount['id'], 1);
          expect(
            state.accountEvents.every((dynamic row) => row['source'] == 1),
            isTrue,
          );
          await screenshot('bank');
          await tester.fling(view, const Offset(-220, 0), 900);
          await tester.pumpAndSettle();
          expect(state.selectedAccount['id'], 2);
          expect(state.accountEvents.single['note'], 'Cash income');
          await screenshot('cash');
          final all = find.widgetWithText(TextButton, 'View all').last;
          await tester.ensureVisible(all);
          await tester.tap(all);
          await tester.pumpAndSettle();
          expect(state.filterAccount, 2);
          expect(state.events.single['note'], 'Cash income');
          await tester.tap(find.text('Accounts').last);
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('account-page-3')));
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<AccountCarouselCard>(
                  find.byKey(const ValueKey('account-card-3')),
                )
                .balance,
            '−₹98,76,54,321.00',
          );
          await screenshot('long-negative');
          await tester.tap(find.byKey(const ValueKey('account-page-all')));
          await tester.pumpAndSettle();
          final top = tester.getTopLeft(view).dy;
          await tester.drag(view, const Offset(0, -150));
          await tester.pumpAndSettle();
          expect(tester.getTopLeft(view).dy, lessThan(top));
          expect(state.selectedAccount, isNull);
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await db.close();
      }
      // ignore: avoid_print
      print('ACCOUNTS_EVIDENCE=${folder.path}');
    });
  }
}
