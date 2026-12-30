part of 'paisaro_glass.dart';

class GlassCell extends StatelessWidget {
  const GlassCell(
      {super.key,
      required this.title,
      required this.icon,
      this.subtitle,
      this.value,
      this.onTap,
      this.color,
      this.compact = false,
      this.selected = false});
  final String title, icon;
  final String? subtitle, value;
  final VoidCallback? onTap;
  final Color? color;
  final bool compact, selected;
  @override
  Widget build(BuildContext context) {
    final scope = GlassScope.of(context);
    final s = scope.skin;
    final tint =
        color ?? (compact ? scope.ink : (scope.light ? s.accent : s.link));
    final info = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title,
              style: glassText(14,
                  weight: compact ? FontWeight.w500 : FontWeight.w600)),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!, style: glassText(12, color: scope.mutedInk))
          ]
        ]);
    final right = value == null
        ? null
        : Text(value!,
            textAlign: TextAlign.end,
            style: glassText(14,
                family: compact ? 'DM' : 'Jakarta', weight: FontWeight.w600));
    final row = ConstrainedBox(
        constraints: BoxConstraints(minHeight: compact ? 58 : 62),
        child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(children: [
              Container(
                  width: compact ? 32 : 37,
                  height: compact ? 32 : 37,
                  decoration: BoxDecoration(
                      color: tint.withAlpha(scope.light ? 46 : 20),
                      borderRadius: BorderRadius.circular(compact ? 11 : 13),
                      border: Border.all(color: scope.hairline)),
                  child: Center(child: GlassGlyph(icon, color: tint))),
              const SizedBox(width: 12),
              Expanded(child: LayoutBuilder(builder: (context, box) {
                if (right == null) return info;
                if (box.maxWidth < 210 ||
                    MediaQuery.textScalerOf(context).scale(14) > 17) {
                  return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [info, const SizedBox(height: 4), right]);
                }
                return Row(children: [
                  Expanded(child: info),
                  const SizedBox(width: 8),
                  Flexible(
                      child:
                          Align(alignment: Alignment.centerRight, child: right))
                ]);
              })),
              if (onTap != null) ...[
                if (selected) ...[
                  const SizedBox(width: 6),
                  GlassGlyph('g832266c79', size: 15, color: s.link)
                ],
                const SizedBox(width: 6),
                GlassGlyph('gf199815ba', size: 17, color: s.muted)
              ]
            ])));
    return onTap == null ? row : GlassTap(onTap: onTap, child: row);
  }
}

class GlassGroup extends StatelessWidget {
  const GlassGroup({super.key, required this.children, this.composer = false});
  final List<Widget> children;
  final bool composer;
  @override
  Widget build(BuildContext context) => GlassPanel(
      light: composer,
      blur: composer,
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: composer ? 0 : 3),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (int i = 0; i < children.length; i++) ...[
          if (i > 0)
            Divider(
                height: 0,
                thickness: 1,
                indent: composer ? 43 : 49,
                color: GlassScope.of(context).hairline),
          children[i]
        ]
      ]));
}

/// Logical positions 0 Home, 1 Accounts, 2 Add, 3 Reports, 4 Search.
/// Slot 2 triggers a modal and must not change the selected tab.
class GlassNav extends StatelessWidget {
  const GlassNav(
      {super.key,
      required this.labels,
      required this.index,
      required this.onTap})
      : assert(labels.length == 5),
        assert(index == null || (index >= 0 && index < 5 && index != 2));
  final List<String> labels;
  final int? index;
  final ValueChanged<int> onTap;
  static const _ids = [
    'g124d6fc10',
    'g26e9cbccb',
    'gfef0672f0',
    'g2be51ad64',
    'gcffc45622'
  ];
  Widget _slot(BuildContext context, int i) {
    final scope = GlassScope.of(context);
    final active = i == index;
    final icon = GlassGlyph(_ids[i],
        size: i == 2 ? 25 : 21,
        color: i == 2
            ? Colors.white
            : active
                ? scope.link
                : scope.ink);
    return Tooltip(
        message: labels[i],
        excludeFromSemantics: true,
        child: GlassTap(
            label: labels[i],
            onTap: () => onTap(i),
            selected: i == 2 ? null : active,
            child: i == 2
                ? Align(
                    alignment: Alignment.center,
                    widthFactor: 1,
                    heightFactor: 1,
                    child: GlassPanel(
                        filled: true,
                        radius: 24,
                        padding: EdgeInsets.zero,
                        child: SizedBox.square(
                            dimension: 46, child: Center(child: icon))))
                : Container(
                    constraints: const BoxConstraints(minHeight: 59),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(38),
                        color: active
                            ? (scope.light
                                ? scope.skin.accent.withAlpha(33)
                                : const Color(0x14ffffff))
                            : null),
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          icon,
                          const SizedBox(height: 5),
                          FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(labels[i],
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  textScaler: MediaQuery.textScalerOf(context)
                                      .clamp(maxScaleFactor: 1.35),
                                  style: glassText(11.5,
                                      color: active ? scope.link : scope.ink,
                                      weight: active
                                          ? FontWeight.w600
                                          : FontWeight.w500)))
                        ]))));
  }

  @override
  Widget build(BuildContext context) => SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 10),
      child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: GlassPanel(
              radius: 40,
              blur: true,
              padding: const EdgeInsets.all(5),
              child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 60),
                  child: Row(children: [
                    for (int i = 0; i < 5; i++)
                      Expanded(child: _slot(context, i))
                  ])))));
}
