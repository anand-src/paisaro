import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisaro/app/design.dart';
import 'package:paisaro/l10n/app_localizations.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

void main() {
  Widget host(Widget child) => MaterialApp(
    theme: Brand.theme(Brightness.dark),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: GlassScope(
      skin: GlassSkin.ruby,
      brightness: Brightness.dark,
      child: Scaffold(
        body: Center(child: SizedBox(width: 390, child: child)),
      ),
    ),
  );

  List<GlassCategory> eight() => [
    for (var i = 1; i <= 8; i++)
      GlassCategory('$i', 'Category $i', GlassSymbol.food),
  ];

  testWidgets('every category stays in the strip when the selection changes', (
    tester,
  ) async {
    String selected = '8';
    late StateSetter setHost;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, set) {
          setHost = set;
          return host(
            GlassCategories(
              title: 'Category',
              viewAll: 'View all',
              selectedId: selected,
              items: eight(),
              onSelect: (id) => set(() => selected = id),
              onViewAll: () {},
            ),
          );
        },
      ),
    );
    await tester.pumpAndSettle();
    // The newly created category is present even though it is the last one.
    expect(find.byKey(const ValueKey('8')), findsOneWidget);
    // Selecting another category only moves the check mark.
    await tester.tap(find.byKey(const ValueKey('1')));
    await tester.pumpAndSettle();
    setHost(() {});
    expect(find.byKey(const ValueKey('8')), findsOneWidget);
    expect(find.byKey(const ValueKey('1')), findsOneWidget);
  });

  testWidgets('the strip scrolls instead of dropping tiles', (tester) async {
    await tester.pumpWidget(
      host(
        GlassCategories(
          title: 'Category',
          viewAll: 'View all',
          selectedId: '8',
          items: eight(),
          onSelect: (_) {},
          onViewAll: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SingleChildScrollView), findsWidgets);
    expect(find.byKey(const ValueKey('6')), findsOneWidget);
  });
}
