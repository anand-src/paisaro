import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/account_widgets.dart';
import 'package:paisaro/app/category_selection.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/app/groups.dart';
import 'package:paisaro/app/loans.dart';
import 'package:paisaro/core/database.dart';
import 'package:paisaro/core/money.dart';
import 'package:paisaro/l10n/app_localizations.dart';
import 'package:paisaro/main.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

Widget host(Widget child) => MaterialApp(
  theme: Brand.theme(Brightness.light),
  locale: const Locale('en'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  home: child,
);

void main() {
  testWidgets(
    'V02: Categories has one Add action in the bar, never over rows',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = Ledger(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.pumpWidget(
        host(
          GroupsPage(db: db, labels: false, hidden: false, category: (s) => s),
        ),
      );
      await tester.pumpAndSettle();
      // One Add action in the bar, never a floating button over rows.
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.byTooltip('Add category'), findsOneWidget);

      // A visible row's edit control opens the prefilled editor. Transport is
      // below the fold at this size, so scroll it in first - the old floating
      // button covered rows exactly like this one.
      await tester.scrollUntilVisible(
        find.text('Transport'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      final transport = find
          .ancestor(of: find.text('Transport'), matching: find.byType(GlassTap))
          .first;
      expect(transport, findsOneWidget);
      await tester.ensureVisible(transport);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transport'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField).first)
            .controller
            ?.text,
        'Transport',
      );
      await tester.tap(
        find.byWidgetPredicate((w) => w is GlassTap && w.label == 'Back'),
      );
      await tester.pumpAndSettle();

      // Add opens exactly one blank form.
      await tester.tap(find.byTooltip('Add category'));
      await tester.pumpAndSettle();
      expect(find.byType(TextFormField), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField))
            .controller
            ?.text,
        isEmpty,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('V03: category chips never break inside a word when it fits', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    final rows = await db.rows('SELECT * FROM categories ORDER BY id');

    const style = TextStyle(fontSize: 12, height: 1.15);
    double measure(String value, double scale) {
      final painter = TextPainter(
        text: TextSpan(text: value, style: style),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.linear(scale),
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    // Widths/text scales where a standard word can physically fit, plus the
    // extreme where it cannot and the layout must simply use the full row.
    for (final (width, scale, strict) in [
      (320.0, 1.0, true),
      (320.0, 1.5, true),
      (360.0, 2.0, true),
      (320.0, 2.0, false),
    ]) {
      tester.view.physicalSize = Size(width, 800);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pumpWidget(
        host(
          Scaffold(
            body: SingleChildScrollView(
              child: CategorySelection(
                rows: rows,
                selected: rows.first['id'] as int,
                name: (s) => s,
                onSelected: (_) {},
                onAdd: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final title in [
        'Entertainment',
        'Subscriptions',
        'Bills & Utilities',
      ]) {
        final finder = find.text(title);
        expect(finder, findsOneWidget, reason: '$title at $width/$scale');
        final rendered = tester.getSize(finder).width;
        final full = measure(title, scale);
        final word = title
            .split(' ')
            .map((w) => measure(w, scale))
            .reduce(math.max);
        if (strict) {
          // Either the whole label fits, or it can break only at a space.
          expect(
            rendered >= full || rendered >= word,
            isTrue,
            reason:
                '$title would break inside a word at $width/$scale '
                '(width $rendered, full $full, longest word $word)',
          );
        } else {
          expect(
            rendered >= width - 40,
            isTrue,
            reason: 'the impossible case still uses the full row width',
          );
        }
      }
      // Selection is not conveyed by colour alone.
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('V04: Search labels income minus expense as net cash flow', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank fixture', 100000);
    await db.post('expense', 25000, 1, category: 1);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [ledger.overrideWithValue(db)],
        child: const Paisaro(),
      ),
    );
    await tester.pumpAndSettle();
    final dynamic state = tester.state(find.byType(Book));
    state.tab = 5;
    await state.load();
    await tester.pumpAndSettle();
    expect(find.textContaining('Net cash flow'), findsWidgets);
    expect(find.text('Net Balance'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'S1: account history heading and action stay inside a narrow row',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        host(
          Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(21),
              child: AccountSectionTitle(
                'A very long account history heading for wrapping',
                action: 'View all',
                onAction: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('View all'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final titleRect = tester.getRect(
        find.text('A very long account history heading for wrapping'),
      );
      final actionRect = tester.getRect(find.text('View all'));
      expect(titleRect.right, lessThanOrEqualTo(320));
      expect(actionRect.left, greaterThanOrEqualTo(titleRect.right - 1));
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('S4: the amount switch is labelled by what it shows', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank fixture', 100000);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [ledger.overrideWithValue(db)],
        child: const Paisaro(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Hide amounts'), findsOneWidget);
    await tester.tap(find.byTooltip('Hide amounts'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Show amounts'), findsOneWidget);
    expect(
      (await db.rows("SELECT value FROM settings WHERE key='hidden'"))
          .single['value'],
      'true',
      reason: 'the saved preference is not inverted',
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('S5: the empty Loans state has one Add action, not two', (
    tester,
  ) async {
    final db = Ledger(NativeDatabase.memory());
    addTearDown(db.close);
    await db.account('Bank', 100000);
    await tester.pumpWidget(
      host(
        Scaffold(
          body: LoansPage(db: db, money: rupees),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Add loan'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);

    await db.createLoan(
      'Car',
      'Bank',
      1,
      100000,
      12,
      6,
      DateTime.now(),
      5,
      false,
      '',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      host(
        Scaffold(
          body: LoansPage(db: db, money: rupees),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Add loan'), findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
