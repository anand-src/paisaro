import 'package:flutter/material.dart';

/// Compatibility wrapper for one centered Material outline glyph. Glass is
/// reserved for navigation, never reproduced as stacked per-icon surfaces.
class GlassIcon extends StatelessWidget {
  const GlassIcon(
    this.icon, {
    super.key,
    this.size = 40,
    this.tint,
    this.onColor = false,
  });
  final IconData icon;
  final double size;
  final Color? tint;
  final bool onColor;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final hue = tint ?? Theme.of(context).colorScheme.primary;
    final foreground = onColor
        ? Colors.white
        : dark
        ? Color.lerp(hue, Colors.white, .6)!
        : Color.lerp(hue, Colors.black, .18)!;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: Icon(icon, size: size * .65, color: foreground),
        ),
      ),
    );
  }
}
