import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/finance_insights.dart';
import '../core/money.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';

class BalanceHistoryChart extends StatefulWidget {
  const BalanceHistoryChart({
    super.key,
    required this.points,
    required this.hidden,
    this.compact = false,
  });
  final List<BalancePoint> points;
  final bool hidden;
  final bool compact;
  @override
  State<BalanceHistoryChart> createState() => _BalanceHistoryChartState();
}

class _BalanceHistoryChartState extends State<BalanceHistoryChart> {
  int? selected;
  @override
  void didUpdateWidget(covariant BalanceHistoryChart old) {
    super.didUpdateWidget(old);
    if (old.points != widget.points) selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final ink = Brand.colors(context).onHero;
    if (widget.points.isEmpty) {
      return SizedBox(
        height: 78,
        child: Center(
          child: Text(
            s.noTransactionsInPeriod,
            style: TextStyle(color: ink, fontSize: 12),
          ),
        ),
      );
    }
    final index = (selected ?? widget.points.length - 1).clamp(
      0,
      widget.points.length - 1,
    );
    final point = widget.points[index];
    void pick(double x, double width) => setState(
      () => selected = (x / width * (widget.points.length - 1)).round().clamp(
        0,
        widget.points.length - 1,
      ),
    );
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: s.balanceHistory,
      increasedValue: widget.hidden
          ? '••••'
          : rupees(
              widget
                  .points[math.min(widget.points.length - 1, index + 1)]
                  .paise,
            ),
      decreasedValue: widget.hidden
          ? '••••'
          : rupees(widget.points[math.max(0, index - 1)].paise),
      value: widget.hidden
          ? '••••'
          : '${rupees(point.paise)}, ${MaterialLocalizations.of(context).formatShortDate(point.date)}',
      onIncrease: () => setState(
        () => selected = math.min(widget.points.length - 1, index + 1),
      ),
      onDecrease: () => setState(() => selected = math.max(0, index - 1)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!widget.compact)
            Text(
              selected == null
                  ? '${s.balanceHistory} · ${s.thisMonth}'
                  : '${MaterialLocalizations.of(context).formatShortDate(point.date)} · ${widget.hidden ? '••••' : rupees(point.paise)}',
              style: TextStyle(fontSize: 11, color: ink),
              maxLines: 2,
            ),
          if (!widget.compact) const SizedBox(height: 8),
          SizedBox(
            height: widget.compact ? 28 : 54,
            child: widget.hidden
                ? const SizedBox.expand()
                : LayoutBuilder(
                    builder: (context, box) => GestureDetector(
                      onTapDown: (event) =>
                          pick(event.localPosition.dx, box.maxWidth),
                      onLongPressMoveUpdate: (event) =>
                          pick(event.localPosition.dx, box.maxWidth),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: Brand.motion(
                          context,
                          const Duration(milliseconds: 400),
                        ),
                        builder: (context, value, _) => ClipRect(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            widthFactor: value,
                            child: CustomPaint(
                              size: Size(
                                box.maxWidth,
                                widget.compact ? 28 : 54,
                              ),
                              painter: _BalancePainter(
                                widget.points,
                                ink,
                                selected,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _BalancePainter extends CustomPainter {
  _BalancePainter(this.points, this.color, this.selected);
  final List<BalancePoint> points;
  final Color color;
  final int? selected;
  @override
  void paint(Canvas canvas, Size size) {
    final minValue = points.map((p) => p.paise).reduce(math.min);
    final maxValue = points.map((p) => p.paise).reduce(math.max);
    Offset at(int i) => Offset(
      i * size.width / math.max(1, points.length - 1),
      size.height -
          5 -
          (points[i].paise - minValue) /
              math.max(1, maxValue - minValue) *
              (size.height - 10),
    );
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < points.length; i++) {
      final previous = at(i - 1), next = at(i);
      path.lineTo(next.dx, previous.dy);
      path.lineTo(next.dx, next.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7,
    );
    final dot = at(selected ?? points.length - 1);
    canvas.drawCircle(dot, 3, Paint()..color = color);
    if (selected != null) {
      canvas.drawLine(
        Offset(dot.dx, 0),
        Offset(dot.dx, size.height),
        Paint()
          ..color = color.withValues(alpha: .4)
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BalancePainter old) =>
      old.points != points || old.selected != selected || old.color != color;
}
