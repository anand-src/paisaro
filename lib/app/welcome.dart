import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import 'design.dart';

/// A finite, native-vector introduction. No downloaded artwork, mock ledger
/// amounts, autoplay loop or additional login is involved.
class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key, required this.onContinue});
  final Future<void> Function() onContinue;
  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  bool busy = false, failed = false;
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context), c = Brand.colors(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduced ? 1 : 0, end: 1),
      duration: reduced ? Duration.zero : const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: (box.maxHeight * .48).clamp(240, 430),
                    child: ClipRect(
                      child: ExcludeSemantics(
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: Transform.translate(
                                offset: Offset(0, (1 - value) * 14),
                                child: CustomPaint(
                                  painter: _WelcomeArt(
                                    Theme.of(context).colorScheme.onSurface,
                                    c.surface,
                                    c.elevated,
                                    c.border,
                                  ),
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Theme.of(context).scaffoldBackgroundColor
                                          .withValues(alpha: 0),
                                      Theme.of(context).scaffoldBackgroundColor,
                                    ],
                                    stops: const [.65, 1],
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              height: MediaQuery.paddingOf(context).top + 16,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Theme.of(context).scaffoldBackgroundColor,
                                      Theme.of(context).scaffoldBackgroundColor
                                          .withValues(alpha: 0),
                                    ],
                                    stops: const [.65, 1],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Opacity(
                      opacity: value,
                      child: Transform.translate(
                        offset: Offset(0, (1 - value) * 12),
                        child: Column(
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 260),
                              child: Text(
                                s.welcomeToPaisaro,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.displayMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              s.welcomeDescription,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                height: 1.5,
                                color: c.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                    child: Opacity(
                      opacity: value,
                      child: Transform.translate(
                        offset: Offset(0, (1 - value) * 8),
                        child: Column(
                          children: [
                            if (failed)
                              Text(
                                s.failed,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: busy
                                    ? null
                                    : () async {
                                        setState(() {
                                          busy = true;
                                          failed = false;
                                        });
                                        try {
                                          await widget.onContinue();
                                        } catch (_) {
                                          if (mounted) {
                                            setState(() {
                                              busy = false;
                                              failed = true;
                                            });
                                          }
                                        }
                                      },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  child: Text(s.getStarted),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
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
}

class _WelcomeArt extends CustomPainter {
  const _WelcomeArt(this.ink, this.surface, this.elevated, this.border);
  final Color ink, surface, elevated, border;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 390, size.height / 360);
    void panel(
      Rect rect,
      double angle,
      Color color,
      void Function(Canvas, Rect) draw,
    ) {
      canvas.save();
      canvas.translate(rect.center.dx, rect.center.dy);
      canvas.rotate(angle);
      final local = Rect.fromCenter(
        center: Offset.zero,
        width: rect.width,
        height: rect.height,
      );
      final path = Path()
        ..addRRect(RRect.fromRectAndRadius(local, const Radius.circular(20)));
      canvas.drawShadow(path, ink.withValues(alpha: .2), 12, false);
      canvas.drawPath(path, Paint()..color = color);
      draw(canvas, local);
      canvas.restore();
    }

    panel(const Rect.fromLTWH(-25, -35, 210, 135), -.45, ink, (c, r) {
      c.drawRRect(
        RRect.fromLTRBR(
          r.left + 20,
          r.top + 20,
          r.left + 48,
          r.top + 42,
          const Radius.circular(5),
        ),
        Paint()..color = surface.withValues(alpha: .45),
      );
      c.drawCircle(
        Offset(r.right - 35, r.bottom - 30),
        14,
        Paint()..color = surface.withValues(alpha: .25),
      );
      c.drawCircle(
        Offset(r.right - 52, r.bottom - 30),
        14,
        Paint()..color = surface.withValues(alpha: .15),
      );
    });
    panel(const Rect.fromLTWH(210, 0, 190, 175), .45, surface, (c, r) {
      c.drawArc(
        Rect.fromCircle(center: const Offset(0, 5), radius: 48),
        -.5,
        math.pi * 1.45,
        false,
        Paint()
          ..color = ink
          ..strokeWidth = 19
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
      c.drawArc(
        Rect.fromCircle(center: const Offset(0, 5), radius: 48),
        math.pi * 1.45,
        math.pi * .32,
        false,
        Paint()
          ..color = border
          ..strokeWidth = 19
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    });
    panel(const Rect.fromLTWH(22, 135, 175, 140), .25, elevated, (c, r) {
      final p = TextPainter(
        text: TextSpan(
          text: '₹',
          style: TextStyle(
            fontSize: 54,
            color: ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(c, const Offset(-20, -40));
      c.drawRRect(
        RRect.fromLTRBR(28, 5, 95, 45, const Radius.circular(14)),
        Paint()..color = surface,
      );
      c.drawCircle(const Offset(48, 25), 7, Paint()..color = ink);
    });
    panel(const Rect.fromLTWH(225, 218, 150, 190), .4, ink, (c, r) {
      c.drawRect(r.deflate(12), Paint()..color = surface);
      for (var i = 0; i < 6; i++) {
        c.drawLine(
          Offset(r.left + 28, r.top + 35 + i * 20),
          Offset(r.right - 28, r.top + 35 + i * 20),
          Paint()
            ..color = border
            ..strokeWidth = 3,
        );
      }
    });
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WelcomeArt old) =>
      old.ink != ink || old.surface != surface;
}
