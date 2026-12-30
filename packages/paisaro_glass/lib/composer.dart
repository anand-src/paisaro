part of 'paisaro_glass.dart';

enum GlassSymbol {
  bank,
  bills,
  cash,
  food,
  freelance,
  fun,
  gifts,
  groceries,
  health,
  interest,
  other,
  personal,
  refund,
  rent,
  salary,
  shopping,
  study,
  travel,
  upi,
  wallet
}

class GlassCategory {
  const GlassCategory(this.id, this.name, this.symbol, {this.customIcon});
  final String id, name;
  final GlassSymbol symbol;
  final Widget? customIcon;
}

class GlassCategories extends StatelessWidget {
  const GlassCategories(
      {super.key,
      required this.items,
      required this.selectedId,
      required this.onSelect,
      required this.title,
      required this.viewAll,
      required this.onViewAll});
  final List<GlassCategory> items;
  final String? selectedId;
  final ValueChanged<String> onSelect;
  final String title, viewAll;
  final VoidCallback onViewAll;

  Widget _item(BuildContext context, GlassCategory c, GlassSkin skin) {
    final scope = GlassScope.of(context);
    final active = c.id == selectedId;
    final variant = active ? skin.name : 'neutral';
    // Neutral glyphs are near-white line art for dark glass; tint them to
    // ink in Light so unselected categories stay visible on tinted panels.
    Widget glyph = Image.asset('assets/Icons/$variant/${c.symbol.name}.png',
        package: _pkg, width: 80, height: 80, excludeFromSemantics: true);
    if (!active && scope.light) {
      glyph = ColorFiltered(
          colorFilter: ColorFilter.mode(scope.ink, BlendMode.srcIn),
          child: glyph);
    }
    return GlassTap(
        key: ValueKey(c.id),
        label: c.name,
        selected: active,
        onTap: () => onSelect(c.id),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox.square(
              dimension: 51,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(
                    child: c.customIcon ??
                        OverflowBox(
                            minWidth: 80,
                            maxWidth: 80,
                            minHeight: 80,
                            maxHeight: 80,
                            child: glyph)),
                if (active)
                  Positioned(
                      right: -2,
                      bottom: -2,
                      child: DecoratedBox(
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              border:
                                  Border.all(color: skin.paper, width: 1.5)),
                          child: const SizedBox.square(
                              dimension: 16,
                              child: Center(
                                  child: GlassGlyph('g832266c79',
                                      size: 12, color: Colors.black))))),
              ])),
          const SizedBox(height: 9),
          Text(c.name,
              textAlign: TextAlign.center,
              style: glassText(12,
                  spacing: -.1,
                  weight: active ? FontWeight.w700 : FontWeight.w500)),
        ]));
  }

  @override
  Widget build(BuildContext context) {
    final skin = GlassScope.of(context).skin;
    return GlassPanel(
        radius: 26,
        light: true,
        shine: skin == GlassSkin.ruby,
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 17),
        child: Column(children: [
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(children: [
                Expanded(
                    child: Text(title,
                        style: glassText(16,
                            weight: FontWeight.w600, spacing: -.3))),
                Flexible(
                    child: Align(
                        alignment: Alignment.centerRight,
                        child: GlassTap(
                            onTap: onViewAll,
                            child:
                                Row(mainAxisSize: MainAxisSize.min, children: [
                              Flexible(
                                  child: Text(viewAll,
                                      style: glassText(13,
                                          family: 'DM',
                                          color: GlassScope.of(context).light
                                              ? skin.accent
                                              : skin.link))),
                              GlassGlyph('g1d13b15d7',
                                  size: 16,
                                  color: GlassScope.of(context).light
                                      ? skin.accent
                                      : skin.link)
                            ])))),
              ])),
          if (items.isNotEmpty) const SizedBox(height: 4),
          LayoutBuilder(builder: (context, box) {
            var wanted = 66.0;
            for (final c in items) {
              for (final word in c.name.split(RegExp(r'\s+'))) {
                final painter = TextPainter(
                    text: TextSpan(
                        text: word,
                        style: glassText(12,
                            weight: FontWeight.w700, spacing: -.1)),
                    textDirection: Directionality.of(context),
                    textScaler: MediaQuery.textScalerOf(context))
                  ..layout();
                if (painter.width + 6 > wanted) wanted = painter.width + 6;
                painter.dispose();
              }
            }
            final count = (box.maxWidth / wanted).floor().clamp(1, 5).toInt();
            final tile = box.maxWidth / count - .05;
            if (items.length > count) {
              // More choices than fit: keep the reference tile size and let
              // the strip scroll instead of dropping any category.
              return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    for (final c in items)
                      SizedBox(width: tile, child: _item(context, c, skin))
                  ]));
            }
            return Wrap(
                runSpacing: 18,
                alignment: WrapAlignment.center,
                children: [
                  for (final c in items)
                    SizedBox(width: tile, child: _item(context, c, skin))
                ]);
          }),
        ]));
  }
}

class GlassKeypad extends StatelessWidget {
  const GlassKeypad(
      {super.key,
      required this.onDigit,
      required this.onDecimal,
      required this.onDelete,
      required this.deleteLabel,
      required this.decimalLabel});
  final ValueChanged<int> onDigit;
  final VoidCallback onDecimal, onDelete;
  final String deleteLabel, decimalLabel;
  Widget _key(int n) {
    final digit = n == 11 ? 0 : n;
    return Expanded(
        child: GlassPanel(
            radius: 23,
            light: true,
            padding: EdgeInsets.zero,
            child: GlassTap(
                label: n == 12
                    ? deleteLabel
                    : n == 10
                        ? decimalLabel
                        : '$digit',
                onTap: n == 12
                    ? onDelete
                    : n == 10
                        ? onDecimal
                        : () => onDigit(digit),
                child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: Center(
                        child: n == 12
                            ? const GlassGlyph('g2a3414b20', size: 24)
                            : Text(n == 10 ? '.' : '$digit',
                                style: glassText(22, family: 'Sora')))))));
  }

  @override
  Widget build(BuildContext context) =>
      Column(mainAxisSize: MainAxisSize.min, children: [
        for (int i = 1; i <= 10; i += 3) ...[
          if (i > 1) const SizedBox(height: 8),
          Row(children: [
            _key(i),
            const SizedBox(width: 8),
            _key(i + 1),
            const SizedBox(width: 8),
            _key(i + 2)
          ])
        ]
      ]);
}

class GlassModes extends StatelessWidget {
  const GlassModes(
      {super.key,
      required this.labels,
      required this.active,
      required this.onSelect,
      this.enabled = true})
      : assert(labels.length == 3),
        assert(active >= 0 && active < 3);
  final List<String> labels;
  final int active;
  final ValueChanged<int> onSelect;
  final bool enabled;
  static const _symbols = ['g3f5074f78', 'g127358cfe', 'gd58f72a9b'];
  Widget _mode(int i) {
    final label = labels[i];
    final selected = i == active;
    final content = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 9),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          GlassGlyph(_symbols[i],
              size: 17, color: selected ? const Color(0xfffffcff) : null),
          const SizedBox(width: 5),
          Flexible(
              child: Text(label,
                  textAlign: TextAlign.center,
                  style: glassText(14,
                      family: 'DM',
                      color: selected ? const Color(0xfffffcff) : null,
                      weight: selected ? FontWeight.w600 : FontWeight.w500))),
        ]));
    return GlassTap(
        label: label,
        onTap: enabled ? () => onSelect(i) : null,
        selected: selected,
        child: Center(
            child: selected
                ? GlassPanel(
                    radius: 25,
                    filled: true,
                    padding: EdgeInsets.zero,
                    child: content)
                : content));
  }

  @override
  Widget build(BuildContext context) => GlassPanel(
      light: true,
      radius: 27,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      child: LayoutBuilder(builder: (context, b) {
        var stack = false;
        for (final label in labels) {
          final p = TextPainter(
              text: TextSpan(
                  text: label,
                  style: glassText(14, family: 'DM', weight: FontWeight.w600)),
              textScaler: MediaQuery.textScalerOf(context),
              textDirection: Directionality.of(context))
            ..layout();
          if (p.width + 34 > b.maxWidth / 3) stack = true;
          p.dispose();
        }
        if (stack) {
          return Column(children: [for (int i = 0; i < 3; i++) _mode(i)]);
        }
        return Row(
            children: [for (int i = 0; i < 3; i++) Expanded(child: _mode(i))]);
      }));
}

/// Controlled composition. Supply live callbacks and sanitized strings from the
/// existing transaction editor. The footer and form scroll together on small screens.
class GlassComposer extends StatelessWidget {
  const GlassComposer(
      {super.key,
      required this.title,
      required this.closeLabel,
      required this.resetLabel,
      required this.onClose,
      required this.onReset,
      required this.modes,
      required this.amountLabel,
      required this.amount,
      required this.onEditAmount,
      required this.mainPanel,
      required this.details,
      required this.action,
      this.labelAction,
      this.error});
  final String title, closeLabel, resetLabel, amountLabel;
  final VoidCallback onClose, onReset, onEditAmount;
  final GlassModes modes;
  final Widget amount, mainPanel, details;
  final GlassAction action;
  final Widget? labelAction, error;

  @override
  Widget build(BuildContext context) {
    final scope = GlassScope.of(context);
    return GlassCanvas(
        composer: true,
        child: SafeArea(
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Column(children: [
                      Expanded(
                          child: SingleChildScrollView(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    ConstrainedBox(
                                        constraints:
                                            const BoxConstraints(minHeight: 52),
                                        child: Row(children: [
                                          Tooltip(
                                              message: closeLabel,
                                              child: GlassTap(
                                                  label: closeLabel,
                                                  onTap: onClose,
                                                  child: const Center(
                                                      child: GlassPanel(
                                                          radius: 22,
                                                          light: true,
                                                          padding:
                                                              EdgeInsets.all(9),
                                                          child: GlassGlyph(
                                                              'gc988cdf37',
                                                              size: 22))))),
                                          Expanded(
                                              child: Text(title,
                                                  textAlign: TextAlign.center,
                                                  style: glassText(19,
                                                      weight: FontWeight.w600,
                                                      spacing: -.45))),
                                          ConstrainedBox(
                                              constraints: const BoxConstraints(
                                                  maxWidth: 78),
                                              child: GlassTap(
                                                  onTap: onReset,
                                                  child: Align(
                                                      widthFactor: 1,
                                                      alignment:
                                                          Alignment.centerRight,
                                                      child: Text(resetLabel,
                                                          style: glassText(13,
                                                              family: 'DM',
                                                              weight: FontWeight
                                                                  .w700,
                                                              color: scope
                                                                  .link))))),
                                        ])),
                                    const SizedBox(height: 12),
                                    Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 2),
                                        child: modes),
                                    GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: onEditAmount,
                                        child: ConstrainedBox(
                                            constraints: const BoxConstraints(
                                                minHeight: 139),
                                            child: Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Text(amountLabel,
                                                      style: glassText(14,
                                                          family: 'Inter',
                                                          color: scope
                                                              .secondaryInk)),
                                                  const SizedBox(height: 6),
                                                  amount,
                                                ]))),
                                    mainPanel,
                                    Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                            2, 16, 2, 0),
                                        child: details),
                                    if (labelAction != null)
                                      Padding(
                                          padding:
                                              const EdgeInsets.only(top: 9),
                                          child: Align(
                                              alignment: Alignment.centerLeft,
                                              child: labelAction!)),
                                    if (error != null)
                                      Semantics(liveRegion: true, child: error),
                                    const SizedBox(height: 8),
                                  ]))),
                      Padding(
                          padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
                          child: action),
                    ])))));
  }
}
