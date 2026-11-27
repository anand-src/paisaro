import 'dart:ui';

import 'package:flutter/material.dart';

import 'design.dart';

/// Blur is clipped to this surface only. An opaque, persisted alternative is
/// available in Settings; reduced-motion/high-contrast users get it by default.
class GlassNavigation extends StatefulWidget {
  const GlassNavigation({
    super.key,
    required this.index,
    required this.titles,
    required this.icons,
    required this.onSelect,
    required this.onAdd,
    required this.addLabel,
    this.opaque = false,
  });

  final int index;
  final List<String> titles;
  final List<IconData> icons;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;
  final String addLabel;
  final bool opaque;

  @override
  State<GlassNavigation> createState() => _GlassNavigationState();
}

class _GlassNavigationState extends State<GlassNavigation> {
  bool automaticOpaque = false, watching = false;
  int warmup = 0, samples = 0, slow = 0;
  int get index => widget.index;
  List<String> get titles => widget.titles;
  List<IconData> get icons => widget.icons;
  ValueChanged<int> get onSelect => widget.onSelect;
  VoidCallback get onAdd => widget.onAdd;
  String get addLabel => widget.addLabel;
  bool get opaque => widget.opaque;

  @override
  void initState() {
    super.initState();
    _watch();
  }

  void _watch() {
    if (!widget.opaque && !watching && !automaticOpaque) {
      WidgetsBinding.instance.addTimingsCallback(_timings);
      watching = true;
    }
  }

  void _stop() {
    if (watching) {
      WidgetsBinding.instance.removeTimingsCallback(_timings);
      watching = false;
    }
  }

  @override
  void didUpdateWidget(covariant GlassNavigation old) {
    super.didUpdateWidget(old);
    if (widget.opaque) {
      _stop();
    } else {
      _watch();
    }
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  void _timings(List<FrameTiming> frames) {
    if (!mounted || automaticOpaque || widget.opaque) return;
    for (final frame in frames) {
      if (warmup++ < 20) continue;
      samples++;
      if (frame.rasterDuration.inMicroseconds > 16667) slow++;
      if (samples >= 30) {
        // A slow raster window is measured on this session, not guessed from
        // device model. Switch only this small surface, once; no oscillation.
        if (slow >= 6) {
          _stop();
          setState(() => automaticOpaque = true);
          return;
        }
        samples = 0;
        slow = 0;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Brand.colors(context);
    final dark = Brand.isDark(context);
    final media = MediaQuery.of(context);
    final solid =
        opaque ||
        automaticOpaque ||
        media.disableAnimations ||
        media.highContrast;
    final height = 68.0 + (media.textScaler.scale(11) - 11).clamp(0, 22) * 6;

    Widget destination(int i) {
      final active = index == i;
      final foreground = active
          ? (dark ? Brand.darkPrimary : Brand.primary)
          : (dark ? c.muted : const Color(0xFF526175));
      return Expanded(
        flex: i == 1 ? 17 : (i == 2 ? 12 : 10),
        child: Semantics(
          button: true,
          selected: active,
          label: titles[i],
          onTap: () => onSelect(i),
          child: ExcludeSemantics(
            child: InkWell(
              onTap: () => onSelect(i),
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icons[i], size: 23, color: foreground),
                    const SizedBox(height: 3),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: active ? 1 : 0),
                      duration: Brand.motion(
                        context,
                        const Duration(milliseconds: 220),
                      ),
                      builder: (context, value, _) => Transform.scale(
                        scaleX: value,
                        child: Container(
                          width: 16,
                          height: 2,
                          color: foreground,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      titles[i],
                      textAlign: TextAlign.center,
                      maxLines: media.textScaler.scale(11) > 15 ? 3 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.1,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                        color: foreground,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final content = Material(
      color: c.surface.withValues(alpha: solid ? 1 : (dark ? .94 : .92)),
      child: Container(
        height: height,
        decoration: BoxDecoration(
          border: Border.all(
            color: dark ? c.border : Colors.white.withValues(alpha: .8),
          ),
          borderRadius: BorderRadius.circular(28),
        ),
        child: Row(
          children: [
            destination(0),
            destination(1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Tooltip(
                message: addLabel,
                child: Semantics(
                  button: true,
                  label: addLabel,
                  onTap: onAdd,
                  child: ExcludeSemantics(
                    child: SizedBox.square(
                      dimension: 48,
                      child: Material(
                        color: dark ? Brand.darkPrimary : Brand.primary,
                        borderRadius: BorderRadius.circular(18),
                        child: InkWell(
                          onTap: onAdd,
                          borderRadius: BorderRadius.circular(18),
                          child: Icon(
                            Icons.add,
                            size: 26,
                            color: dark ? Brand.darkBackground : Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            destination(2),
            destination(3),
          ],
        ),
      ),
    );

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: dark ? .18 : .07),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: solid
              ? content
              : BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: content,
                ),
        ),
      ),
    );
  }
}
