import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

part 'composer.dart';
part 'shell.dart';

const _pkg = 'paisaro_glass';
bool _registered = false;

/// Call once after WidgetsFlutterBinding.ensureInitialized().
void registerGlassLicences() {
  if (_registered) return;
  _registered = true;
  LicenseRegistry.addLicense(() async* {
    for (final name in [
      'dm-sans',
      'inter',
      'lucide',
      'phosphor',
      'plus-jakarta-sans',
      'sora'
    ]) {
      final body = await rootBundle
          .loadString('packages/$_pkg/assets/Licences/$name.txt');
      yield LicenseEntryWithLineBreaks(['Paisaro Glass / $name'], body);
    }
  });
}

enum GlassSkin {
  ruby(Color(0xff040405), Color(0xfff0304c), Color(0xffff8797),
      Color(0xffbbb4bf), Color(0xff181416), Color(0x1bffffff)),
  cobalt(Color(0xff020419), Color(0xff4765ff), Color(0xffb8ccff),
      Color(0xffc4cfef), Color(0xff101633), Color(0x2ed5e0ff));

  const GlassSkin(
      this.canvas, this.accent, this.link, this.muted, this.paper, this.edge);
  final Color canvas, accent, link, muted, paper, edge;
}

/// A null [color] inherits from the enclosing [DefaultTextStyle], so one
/// layout can render on the dark glass and on the light glass unchanged.
TextStyle glassText(double size,
        {FontWeight weight = FontWeight.w500,
        String family = 'Jakarta',
        Color? color,
        double spacing = -.18}) =>
    TextStyle(
        fontFamily: family,
        package: _pkg,
        fontSize: size,
        fontWeight: weight,
        letterSpacing: spacing,
        color: color,
        height: 1.28);

class GlassScope extends InheritedWidget {
  const GlassScope(
      {super.key,
      required this.skin,
      required super.child,
      this.opaque = false,
      this.brightness = Brightness.dark});
  final GlassSkin skin;
  final bool opaque;
  final Brightness brightness;
  bool get light => brightness == Brightness.light;
  Color get ink => light ? const Color(0xff1c1822) : const Color(0xfffffcff);
  Color get mutedInk =>
      light ? const Color(0x991c1822) : const Color(0x99ffffff);
  Color get link => !light
      ? skin.link
      : skin == GlassSkin.ruby
          ? const Color(0xffac1532)
          : const Color(0xff2745bc);
  Color get secondaryInk => light ? mutedInk : skin.muted;
  Color get positive =>
      light ? const Color(0xff08663f) : const Color(0xff8be2b4);
  Color get negative =>
      light ? const Color(0xffb11736) : const Color(0xffff8797);
  Color readableTint(Color tint) => light && tint.computeLuminance() > .22
      ? Color.lerp(tint, ink, .52)!
      : tint;
  Color get hairline =>
      light ? const Color(0x1a1c1822) : const Color(0x18ffffff);

  /// Skin-tinted opaque light canvas: warm blush for Ruby Black, cool ice
  /// for Cobalt Blue, so the chosen glass colour stays recognisable in
  /// light brightness instead of collapsing into neutral white.
  Color get lightCanvas => skin == GlassSkin.ruby
      ? const Color(0xfff7e8ec)
      : const Color(0xffe8f0fc);
  static GlassScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GlassScope>() ??
      const GlassScope(skin: GlassSkin.ruby, child: SizedBox.shrink());
  @override
  bool updateShouldNotify(GlassScope old) =>
      skin != old.skin || opaque != old.opaque || brightness != old.brightness;
}

/// Applies the glass foreground to plain text and icons for the current
/// brightness. Use above sheet bodies that are not inside [GlassCanvas].
class GlassInk extends StatelessWidget {
  const GlassInk({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final scope = GlassScope.of(context);
    return DefaultTextStyle.merge(
        style: TextStyle(color: scope.ink),
        child: IconTheme.merge(
            data: IconThemeData(color: scope.ink), child: child));
  }
}

/// Use above an opaque route body. The PNG contains only the CSS decoration.
/// [bare] paints only the sky behind [child], keeping the host's own text theme.
class GlassCanvas extends StatelessWidget {
  const GlassCanvas(
      {super.key,
      required this.child,
      this.composer = false,
      this.bare = false});
  final Widget child;
  final bool composer, bare;
  @override
  Widget build(BuildContext context) {
    final scope = GlassScope.of(context);
    final skin = scope.skin;
    final sky = skin.name + (composer ? '' : 'plus');
    final decoration = scope.light
        ? DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.alphaBlend(
                      skin.accent.withAlpha(66), scope.lightCanvas),
                  scope.lightCanvas,
                  Color.alphaBlend(
                      skin.accent.withAlpha(26), scope.lightCanvas),
                ],
                stops: const [0, .45, 1],
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(1, .12),
                  radius: .83,
                  colors: [skin.accent.withAlpha(36), skin.accent.withAlpha(0)],
                ),
              ),
            ),
          )
        : !scope.opaque
            ? RepaintBoundary(
                child: Image.asset('assets/sky/$sky.png',
                    package: _pkg,
                    fit: BoxFit.fill,
                    excludeFromSemantics: true))
            : const SizedBox.shrink();
    if (bare) {
      return Stack(fit: StackFit.expand, children: [
        decoration,
        DefaultTextStyle(style: glassText(14, color: scope.ink), child: child)
      ]);
    }
    return Material(
        color: scope.light ? scope.lightCanvas : skin.canvas,
        child: Stack(fit: StackFit.expand, children: [
          decoration,
          DefaultTextStyle(
              style: glassText(14, color: scope.ink), child: child),
        ]));
  }
}

class GlassGlyph extends StatelessWidget {
  const GlassGlyph(this.id, {super.key, this.size = 20, this.color});
  final String id;
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) => Image.asset('assets/glyphs/$id.png',
      package: _pkg,
      width: size,
      height: size,
      color: color ?? GlassScope.of(context).ink,
      excludeFromSemantics: true,
      filterQuality: FilterQuality.medium);
}

/// For inputs whose enclosing glass panel already supplies the surface.
/// Material applies state borders separately, even with border set to none.
class GlassInputDecoration extends InputDecoration {
  const GlassInputDecoration({
    super.labelText,
    super.labelStyle,
    super.counterText,
    super.hintText,
    super.hintStyle,
    super.prefixText,
    super.prefixStyle,
    super.suffixText,
    super.suffixIcon,
    super.errorText,
    super.errorMaxLines,
    super.isDense,
    super.isCollapsed,
    super.contentPadding,
  }) : super(
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
        );
}

class GlassPanel extends StatelessWidget {
  const GlassPanel(
      {super.key,
      required this.child,
      this.radius = 23,
      this.padding = const EdgeInsets.symmetric(horizontal: 17, vertical: 16),
      this.shine = false,
      this.blur = false,
      this.filled = false,
      this.light = false,
      this.accent});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool shine, blur, filled, light;
  final Color? accent;
  @override
  Widget build(BuildContext context) {
    final scope = GlassScope.of(context);
    final s = scope.skin;
    final solid = scope.opaque || MediaQuery.highContrastOf(context);
    // In light brightness every panel is a fully opaque, clearly
    // skin-tinted surface (visible blush for Ruby Black, visible ice blue
    // for Cobalt Blue): no gradient or shine wash, so
    // nothing reads as translucent glass over the canvas. Dark mode keeps
    // the translucent glass treatment.
    final base = filled
        ? const Color(0xff050508)
        : scope.light
            ? light
                ? scope.skin == GlassSkin.ruby
                    ? const Color(0xfffbeff3)
                    : const Color(0xfff2f7ff)
                : scope.skin == GlassSkin.ruby
                    ? const Color(0xfff9e4ea)
                    : const Color(0xffe6effb)
            : solid
                ? s.paper
                : light
                    ? Colors.transparent
                    : s == GlassSkin.ruby
                        ? const Color(0x7009080e)
                        : const Color(0x6b020624);
    final r = BorderRadius.circular(radius);
    final paint = BoxDecoration(
        borderRadius: r,
        border: Border.all(
            color: filled
                ? const Color(0x40ffffff)
                : scope.light
                    ? scope.skin == GlassSkin.ruby
                        ? const Color(0x28f0304c)
                        : const Color(0x284765ff)
                    : s.edge),
        color: base,
        gradient: scope.light && !filled
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: filled
                    ? [
                        Color.alphaBlend((accent ?? s.link).withAlpha(100),
                            accent ?? s.accent),
                        accent ?? s.accent,
                        Color.alphaBlend((accent ?? s.accent).withAlpha(214),
                            const Color(0xff050508))
                      ]
                    : light
                        ? [
                            s == GlassSkin.ruby
                                ? const Color(0x11ffffff)
                                : const Color(0x1effffff),
                            const Color(0x09ffffff),
                            const Color(0x0dffffff)
                          ]
                        : const [Color(0x13ffffff), Color(0x05ffffff)]));
    Widget content = DecoratedBox(
        decoration: paint,
        child: DecoratedBox(
            decoration: BoxDecoration(
                borderRadius: r,
                // No shine wash in light mode: it fades to transparent and
                // makes the panel look see-through over the canvas.
                gradient: shine && !solid && !scope.light
                    ? RadialGradient(
                        center: const Alignment(-.9, -1),
                        radius: 1.45,
                        colors: [s.accent.withAlpha(72), s.accent.withAlpha(0)])
                    : null,
                border: Border.all(
                    color: filled
                        ? Colors.white.withAlpha(42)
                        : scope.light
                            ? s.accent.withAlpha(14)
                            : Colors.white.withAlpha(14))),
            child: Padding(
                padding: padding.add(const EdgeInsets.all(1)), child: child)));
    // Backdrop blur is a dark-glass material only; in light mode it frosts
    // foreground surfaces grey, so light panels stay crisp and unblurred.
    if (blur && !solid && !filled && !scope.light) {
      content = BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20), child: content);
    }
    return DecoratedBox(
        decoration: BoxDecoration(
            borderRadius: r,
            boxShadow: solid
                ? null
                : [
                    BoxShadow(
                        color: filled
                            ? s.accent.withAlpha(56)
                            : scope.light
                                ? scope.link.withAlpha(19)
                                : const Color(0x21000000),
                        blurRadius: filled ? 22 : 13,
                        offset: Offset(0, scope.light && !filled ? 2 : 5))
                  ]),
        child: ClipRRect(borderRadius: r, child: content));
  }
}

class GlassTap extends StatelessWidget {
  const GlassTap(
      {super.key,
      required this.onTap,
      required this.child,
      this.label,
      this.selected});
  final VoidCallback? onTap;
  final Widget child;
  final String? label;
  final bool? selected;
  @override
  Widget build(BuildContext context) => Semantics(
      button: true,
      enabled: onTap != null,
      selected: selected,
      label: label,
      child: Material(
          type: MaterialType.transparency,
          child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: onTap,
              child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(minHeight: 48, minWidth: 48),
                  child: ExcludeSemantics(
                      excluding: label != null, child: child)))));
}

class GlassAction extends StatelessWidget {
  const GlassAction(
      {super.key,
      required this.text,
      required this.onPressed,
      this.busy = false,
      this.leading,
      this.danger = false});
  final String text;
  final VoidCallback? onPressed;
  final bool busy;
  final Widget? leading;
  final bool danger;
  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null || busy;
    return GlassPanel(
        filled: enabled,
        accent: danger ? Theme.of(context).colorScheme.error : null,
        radius: 32,
        padding: EdgeInsets.zero,
        child: GlassTap(
            label: text,
            onTap: busy ? null : onPressed,
            child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 55),
                child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (busy)
                            const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))
                          else if (leading != null)
                            Opacity(
                                opacity: enabled ? 1 : .5,
                                child: switch (leading) {
                                  GlassGlyph(:final id, :final size)
                                      when enabled =>
                                    GlassGlyph(id,
                                        size: size, color: Colors.white),
                                  _ => leading!,
                                }),
                          if (busy || leading != null) const SizedBox(width: 9),
                          Flexible(
                              child: Text(text,
                                  textAlign: TextAlign.center,
                                  style: glassText(16,
                                      family: 'DM',
                                      weight: FontWeight.w600,
                                      spacing: -.3,
                                      color: enabled
                                          ? const Color(0xfffffcff)
                                          : GlassScope.of(context).mutedInk))),
                        ])))));
  }
}

/// Strings must already be localized, formatted and privacy-filtered by the app.
/// No previous amount is retained for a transition or accessibility announcement.
class GlassAmount extends StatelessWidget {
  const GlassAmount(
      {super.key,
      required this.whole,
      required this.fraction,
      required this.spoken,
      this.symbol = '₹',
      this.home = false,
      this.caret = false});
  final String whole, fraction, symbol, spoken;
  final bool home, caret;
  @override
  Widget build(BuildContext context) => Semantics(
      label: spoken,
      excludeSemantics: true,
      child: LayoutBuilder(builder: (context, box) {
        // The fraction is secondary ink: it must stay legible on the light
        // glass too, where white at 60% is invisible.
        final light = Theme.of(context).brightness == Brightness.light;
        final fractionColor =
            light ? const Color(0x991c1822) : const Color(0x99ffffff);
        TextSpan line(double size) => TextSpan(
                style: glassText(size,
                        weight: FontWeight.w600, spacing: home ? -1.8 : -2.6)
                    .copyWith(
                        height: 1.2,
                        fontFeatures: const [ui.FontFeature.tabularFigures()]),
                children: [
                  if (symbol.isNotEmpty)
                    TextSpan(
                        text: '$symbol ',
                        style: glassText(size * (home ? 30 / 46 : 34 / 55),
                            family: 'Inter', spacing: 0)),
                  TextSpan(text: whole),
                  TextSpan(
                      text: fraction,
                      style: glassText(size * (home ? 39 / 46 : 44 / 55),
                          weight: FontWeight.w600,
                          color: fractionColor,
                          spacing: -1.9)),
                  if (caret)
                    TextSpan(
                        text: '|',
                        style: glassText(size * .82,
                            weight: FontWeight.w300,
                            color: light
                                ? const Color(0xCC1C1822)
                                : const Color(0xCCFFFFFF)))
                ]);
        double size = home ? 54 : 55;
        final scaler = MediaQuery.textScalerOf(context);
        while (size > 24) {
          final p = TextPainter(
              text: line(size),
              textDirection: TextDirection.ltr,
              textScaler: scaler)
            ..layout();
          final fits = p.width <= box.maxWidth - 2;
          p.dispose();
          if (fits) break;
          size -= 1;
        }
        return Center(
            child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Text.rich(line(size),
                    textDirection: TextDirection.ltr, softWrap: false)));
      }));
}
