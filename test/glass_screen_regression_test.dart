import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:paisaro/app/account_widgets.dart';
import 'package:paisaro/app/label_editor.dart';
import 'package:paisaro/app/lending.dart';
import 'package:paisaro/app/loan_screens.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/money.dart';
import 'package:paisaro/main.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

void main() {
  setUpAll(() async {
    final manifest =
        jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
    for (final family in manifest) {
      final loader = FontLoader(family['family'] as String);
      for (final font in family['fonts'] as List) {
        loader.addFont(rootBundle.load(font['asset'] as String));
      }
      await loader.load();
    }
  });
  for (final mode in ['light', 'dark']) {
    testWidgets('Home, accounts, reports and editors in $mode mode', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(412, 895);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await db.account(
        'Everyday',
        36999900,
        holder: 'Anaya',
        lastFour: '1234',
        color: 1,
      );
      const large = 2587894893475132100;
      await db.account('Savings', large, color: 0);
      await db.setting('theme', mode);
      await db.setting('profile_name', 'Anaya Patel');
      final photo = (await rootBundle.load('assets/brand/logo.png')).buffer
          .asUint8List();
      await db.setting('profile_photo', base64Encode(photo));
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: ProviderScope(
            overrides: [ledger.overrideWithValue(db)],
            child: const Paisaro(),
          ),
        ),
      );
      Future<void> check(String name) async {
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (!const bool.fromEnvironment('CAPTURE_UI')) return;
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await tester.pumpAndSettle();
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(key),
        );
        await tester.runAsync(() async {
          final image = await boundary.toImage();
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          await Directory('build/ui-check').create(recursive: true);
          await File('build/ui-check/$name-$mode.png')
              .writeAsBytes(png!.buffer.asUint8List());
        });
      }

      await tester.pumpAndSettle();
      expect(find.text('Today'), findsNothing);
      expect(find.textContaining('No transactions yet'), findsOneWidget);
      final avatar = find.descendant(
        of: find.byTooltip('Edit profile'),
        matching: find.byType(Image),
      );
      expect(tester.widget<Image>(avatar).image, isA<MemoryImage>());
      final dynamic book = tester.state(find.byType(Book));
      final now = DateTime.now();
      await db.post(
        'expense',
        50000,
        1,
        category: 1,
        date: DateTime(now.year, now.month, now.day - 1),
      );
      await db.post(
        'income',
        500000,
        1,
        category: 14,
        date: DateTime(now.year, now.month, now.day - 1),
      );
      await book.load();
      await check('home');
      expect(find.text('Today'), findsNothing);
      expect(find.text('Yesterday'), findsOneWidget);
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor,
        Colors.transparent,
      );
      final nav = find.byType(GlassNav);
      tester.widget<GlassNav>(nav).onTap(1);
      await check('accounts');
      final balance = find.descendant(
        of: find.byType(AccountValueRow),
        matching: find.text(rupees(large)),
      );
      expect(balance, findsOneWidget);
      expect(
        tester.renderObject<RenderParagraph>(balance).didExceedMaxLines,
        isFalse,
      );
      tester.widget<GlassNav>(nav).onTap(3);
      await check('reports');
      final chart = find.byKey(const ValueKey('report-bar'));
      final currentMonth = find.descendant(
        of: chart,
        matching: find.text(DateFormat.MMM('en').format(now)),
      );
      expect(
        tester.getRect(chart).contains(tester.getCenter(currentMonth)),
        isTrue,
      );
      tester.widget<GlassNav>(nav).onTap(0);
      await tester.pumpAndSettle();
      await db.setting('profile_photo', 'invalid-base64');
      await book.load();
      await tester.pumpAndSettle();
      expect(avatar, findsNothing);
      expect(find.text('AP'), findsOneWidget);

      Future<void> push(Widget page) async {
        Navigator.of(tester.element(find.byType(Book)))
            .push<void>(MaterialPageRoute(builder: (_) => page));
        await tester.pumpAndSettle();
      }

      Future<void> back() async {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }

      void checkFields() {
        for (final field in tester.widgetList<TextField>(
          find.byType(TextField),
        )) {
          expect(field.decoration?.filled, isFalse);
          expect(field.decoration?.focusedBorder, InputBorder.none);
          expect(field.decoration?.enabledBorder, InputBorder.none);
        }
      }

      await push(AddLoanPage(db: db, money: rupees));
      await check('loan');
      checkFields();
      final fields = tester
          .widgetList<TextField>(find.byType(TextField))
          .toList();
      expect(fields.first.keyboardType, TextInputType.text);
      expect(fields[1].keyboardType, TextInputType.text);
      expect(
        fields[2].keyboardType,
        const TextInputType.numberWithOptions(decimal: true),
      );
      expect(fields.last.keyboardType, TextInputType.text);
      await back();
      await push(LendingPage(db: db, money: rupees));
      await check('lending');
      expect(find.text('0 people'), findsNWidgets(2));
      await tester.tap(find.text('New record'));
      await check('record');
      expect(find.text('0.00'), findsOneWidget);
      checkFields();
      await back();
      await back();
      final editing = editLabel(tester.element(find.byType(Book)), db);
      await check('label');
      checkFields();
      tester.view.viewInsets = const FakeViewPadding(bottom: 340);
      addTearDown(tester.view.resetViewInsets);
      await tester.enterText(find.byType(TextField).first, 'Travel');
      await check('label-keyboard');
      expect(tester.getBottomLeft(find.text('Save')).dy, lessThan(555));
      await back();
      expect(await editing, isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
