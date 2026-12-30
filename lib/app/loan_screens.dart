import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import '../core/database.dart';
import '../core/emi.dart';
import '../core/money.dart';
import '../l10n/app_localizations.dart';

/// Shared glass building blocks for the Loans & EMI reference screens.
///
/// Geometry follows the reference canvas (412 wide, 21 side padding, 23 px
/// panes) and every colour comes from the active [GlassSkin].
GlassSkin _skin(BuildContext context) => GlassScope.of(context).skin;

TextStyle _faint(BuildContext context, [double size = 12.5]) {
  final scope = GlassScope.of(context);
  return glassText(
    size,
    family: 'Inter',
    color: scope.light ? scope.mutedInk : scope.skin.muted,
  );
}

TextStyle _body(BuildContext context, [double size = 13.5]) {
  final scope = GlassScope.of(context);
  return glassText(
    size,
    family: 'Inter',
    color: scope.light
        ? scope.ink
        : _skin(context) == GlassSkin.ruby
        ? const Color(0xFFD0CBD2)
        : const Color(0xFFD8E0FF),
  );
}

TextStyle _amountStyle(double size) =>
    glassText(size, weight: FontWeight.w600, spacing: -0.35);

String _rateText(int basisPoints) {
  final value = basisPoints / 100;
  return '${value == value.roundToDouble() ? value.round() : value}%';
}

String _plainAmount(int paise) =>
    '${paise ~/ 100}.${(paise % 100).toString().padLeft(2, '0')}';

String _mediumDate(BuildContext context, DateTime date) => DateFormat(
  'd MMM yyyy',
  Localizations.localeOf(context).toLanguageTag(),
).format(date);

String _longDate(BuildContext context, DateTime date) => DateFormat(
  'd MMMM yyyy',
  Localizations.localeOf(context).toLanguageTag(),
).format(date);

String _monthYear(BuildContext context, DateTime date) => DateFormat(
  'MMMM yyyy',
  Localizations.localeOf(context).toLanguageTag(),
).format(date);

DateTime _stampDate(Object? stamp) =>
    DateTime.fromMillisecondsSinceEpoch(stamp as int);

Widget _circleAction(
  BuildContext context, {
  required String glyph,
  required String label,
  VoidCallback? onTap,
}) => SizedBox.square(
  dimension: 48,
  child: Center(
    child: GlassTap(
      label: label,
      onTap: onTap,
      child: GlassPanel(
        light: true,
        radius: 30,
        padding: EdgeInsets.zero,
        child: SizedBox.square(
          dimension: 41,
          child: Center(child: GlassGlyph(glyph, size: 20)),
        ),
      ),
    ),
  ),
);

Widget _topBar(
  BuildContext context,
  String title, {
  String? actionGlyph,
  String? actionLabel,
  String? actionText,
  VoidCallback? onAction,
  bool showBack = true,
}) => SizedBox(
  height: 55,
  child: Row(
    children: [
      if (showBack)
        _circleAction(
          context,
          glyph: 'g7bd42deba',
          label: MaterialLocalizations.of(context).backButtonTooltip,
          onTap: () => Navigator.maybePop(context),
        )
      else
        const SizedBox(width: 48),
      Expanded(
        child: Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: glassText(18, weight: FontWeight.w600, spacing: -0.55),
        ),
      ),
      if (actionGlyph != null)
        _circleAction(
          context,
          glyph: actionGlyph,
          label: actionLabel ?? title,
          onTap: onAction,
        )
      else if (actionText != null)
        SizedBox(
          width: 48,
          child: TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              actionText,
              style: glassText(
                13.5,
                weight: FontWeight.w600,
                color: GlassScope.of(context).link,
              ),
            ),
          ),
        )
      else
        const SizedBox(width: 48),
    ],
  ),
);

Widget _pane(
  BuildContext context, {
  required Widget child,
  bool shine = false,
  EdgeInsetsGeometry padding = const EdgeInsets.all(16),
  double radius = 23,
}) => GlassPanel(
  light: true,
  shine: shine,
  radius: radius,
  padding: padding,
  child: child,
);

Widget _thinPane(BuildContext context, {required Widget child}) => _pane(
  context,
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
  child: child,
);

Widget _partHeader(BuildContext context, String title, {Widget? trailing}) =>
    Padding(
      padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: glassText(16, weight: FontWeight.w600, spacing: -0.45),
            ),
          ),
          if (trailing != null)
            Flexible(
              child: Padding(
                padding: const EdgeInsets.only(left: 8),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: trailing,
                ),
              ),
            ),
        ],
      ),
    );

Widget _flag(BuildContext context, String text, {bool good = false}) {
  final skin = _skin(context);
  final color = good
      ? GlassScope.of(context).positive
      : GlassScope.of(context).link;
  return Container(
    height: 25,
    constraints: const BoxConstraints(maxWidth: 170),
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(
      color: good
          ? const Color(0x1757EB9C)
          : skin.accent.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(50),
      border: Border.all(color: Colors.white.withValues(alpha: 0.047)),
    ),
    child: Center(
      widthFactor: 1,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          style: glassText(
            11.4,
            weight: FontWeight.w600,
            color: color,
            spacing: 0.03,
          ),
        ),
      ),
    ),
  );
}

Widget _iconTile(
  BuildContext context,
  String glyph, {
  Color? tint,
  double size = 37,
  double radius = 13,
}) {
  final scope = GlassScope.of(context);
  final color = tint == null ? scope.link : scope.readableTint(tint);
  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0x15FFFFFF), Color(0x02FFFFFF)],
      ),
      color: color.withValues(alpha: 0.09),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.white.withValues(alpha: 0.047)),
      boxShadow: [
        BoxShadow(
          color: Colors.white.withValues(alpha: 0.14),
          blurRadius: 1,
          offset: const Offset(0, 1),
        ),
      ],
    ),
    child: Center(
      child: GlassGlyph(glyph, size: size * 0.54, color: color),
    ),
  );
}

Widget _chevron(BuildContext context) => Padding(
  padding: const EdgeInsets.only(left: 6),
  child: GlassGlyph(
    'g869254026',
    size: 16,
    color: GlassScope.of(context).mutedInk,
  ),
);

Widget _cell(
  BuildContext context, {
  required String icon,
  required String title,
  String? subtitle,
  Widget? trailing,
  Color? tint,
  VoidCallback? onTap,
  bool chevron = false,
}) {
  final row = ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 62),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          _iconTile(context, icon, tint: tint),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: glassText(14, weight: FontWeight.w500, spacing: -0.2),
                ),
                if (subtitle != null)
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: glassText(
                      12,
                      family: 'Inter',
                      color: GlassScope.of(context).secondaryInk,
                      spacing: -0.1,
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            Flexible(
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(fit: BoxFit.scaleDown, child: trailing),
              ),
            ),
          ],
          if (chevron) _chevron(context),
        ],
      ),
    ),
  );
  return onTap == null ? row : GlassTap(onTap: onTap, child: row);
}

Widget _kpis(BuildContext context, List<(String, String)> items) => Padding(
  padding: const EdgeInsets.only(top: 15),
  child: IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0)
            Container(width: 1, color: GlassScope.of(context).hairline),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: i == 0 ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(items[i].$1, style: _faint(context)),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      items[i].$2,
                      maxLines: 1,
                      style: _amountStyle(16.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    ),
  ),
);

Widget _valueRow(
  BuildContext context,
  String label,
  String value, {
  bool divider = false,
}) => Container(
  height: 45,
  decoration: divider
      ? BoxDecoration(
          border: Border(
            top: BorderSide(color: Colors.white.withValues(alpha: 0.075)),
          ),
        )
      : null,
  child: Row(
    children: [
      Expanded(child: Text(label, style: _body(context))),
      const SizedBox(width: 10),
      Flexible(
        child: Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.end,
          style: _amountStyle(13.5),
        ),
      ),
    ],
  ),
);

Widget _primaryAction(
  BuildContext context, {
  required String text,
  required VoidCallback? onPressed,
  String glyph = 'g38e28494f',
  String? trailing,
}) {
  final skin = _skin(context);
  final enabled = onPressed != null;
  return Container(
    height: 55,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(32),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: enabled
            ? [
                Color.alphaBlend(
                  Colors.white.withValues(alpha: 0.22),
                  skin.accent,
                ),
                skin.accent,
                Color.alphaBlend(
                  Colors.black.withValues(alpha: 0.18),
                  skin.accent,
                ),
              ]
            : [
                skin.accent.withValues(alpha: 0.35),
                skin.accent.withValues(alpha: 0.3),
              ],
      ),
      boxShadow: enabled
          ? [
              BoxShadow(
                color: skin.accent.withValues(alpha: 0.17),
                blurRadius: 18,
                offset: const Offset(0, 4),
              ),
            ]
          : null,
    ),
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        disabledForegroundColor: Colors.white.withValues(alpha: 0.55),
        shadowColor: Colors.transparent,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 15),
        minimumSize: const Size.fromHeight(55),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GlassGlyph(glyph, size: 20, color: Colors.white),
          const SizedBox(width: 9),
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: glassText(
                16,
                family: 'DM',
                weight: FontWeight.w600,
                spacing: -0.3,
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                trailing,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: glassText(
                  16,
                  family: 'DM',
                  weight: FontWeight.w600,
                  spacing: -0.3,
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

Widget _glassPage(
  BuildContext context, {
  required String title,
  String? actionGlyph,
  String? actionLabel,
  String? actionText,
  VoidCallback? onAction,
  required List<Widget> children,
  Widget? footer,
  EdgeInsetsGeometry padding = const EdgeInsets.fromLTRB(20, 14, 20, 8),
}) => Scaffold(
  backgroundColor: Colors.transparent,
  body: GlassCanvas(
    child: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _topBar(
              context,
              title,
              actionGlyph: actionGlyph,
              actionLabel: actionLabel,
              actionText: actionText,
              onAction: onAction,
            ),
          ),
          Expanded(
            child: ListView(
              padding: padding,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: children,
            ),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
              child: footer,
            ),
        ],
      ),
    ),
  ),
);

Widget _errorLine(BuildContext context, String? error) => error == null
    ? const SizedBox.shrink()
    : Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Semantics(
          liveRegion: true,
          child: Text(
            error,
            style: glassText(
              12.5,
              family: 'Inter',
              color: GlassScope.of(context).negative,
            ),
          ),
        ),
      );

// ---------------------------------------------------------------------------
// 005 - Loan details
// ---------------------------------------------------------------------------

class LoanDetailsPage extends StatefulWidget {
  const LoanDetailsPage({
    super.key,
    required this.db,
    required this.loanId,
    required this.money,
  });
  final Ledger db;
  final int loanId;
  final String Function(int) money;

  @override
  State<LoanDetailsPage> createState() => _LoanDetailsPageState();
}

class _LoanDetailsPageState extends State<LoanDetailsPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  late Future<(Map<String, dynamic>, List<Map<String, dynamic>>)> rows;

  Future<(Map<String, dynamic>, List<Map<String, dynamic>>)> _load() async {
    final loan = (await widget.db.query('SELECT * FROM loans WHERE id=?', [
      widget.loanId,
    ])).single;
    final installments = await widget.db.query(
      'SELECT * FROM installments WHERE loan=? ORDER BY number',
      [widget.loanId],
    );
    return (loan, installments);
  }

  @override
  void initState() {
    super.initState();
    rows = _load();
  }

  void _reload() {
    if (mounted) {
      setState(() {
        rows = _load();
      });
    }
  }

  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: rows,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _glassPage(
            context,
            title: s.loanDetails,
            children: [Text(s.failed, style: _body(context))],
          );
        }
        if (!snapshot.hasData) {
          return _glassPage(
            context,
            title: s.loanDetails,
            children: const [LinearProgressIndicator()],
          );
        }
        final (loan, installments) = snapshot.data!;
        final unpaid = installments.where((i) => i['paid'] == null).toList();
        final paid = installments.length - unpaid.length;
        final remaining = unpaid.fold<int>(
          0,
          (sum, i) => sum + (i['principal'] as int),
        );
        final next = unpaid.firstOrNull;
        final total = installments.length;
        final progress = total == 0 ? 0.0 : paid / total;
        final nextDate = next == null ? null : _stampDate(next['due']);
        return _glassPage(
          context,
          title: loan['name'] as String,
          actionGlyph: 'gf5ee881c2',
          actionLabel: s.paymentHistory,
          onAction: () => _open(
            EmiHistoryPage(
              db: widget.db,
              money: widget.money,
              loanId: widget.loanId,
            ),
          ),
          children: [
            _pane(
              context,
              shine: true,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.loanPrincipalLeft, style: _faint(context)),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                widget.money(remaining),
                                style: glassText(
                                  28,
                                  weight: FontWeight.w600,
                                  spacing: -1,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              loan['lender'] as String,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _faint(context),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      _RingMeter(
                        value: progress,
                        center: '$paid / $total',
                        caption: s.loanPaidWord,
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 15),
                    child: Divider(
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.075),
                    ),
                  ),
                  _kpis(context, [
                    (s.loanOriginal, widget.money(loan['principal'] as int)),
                    (s.interest, _rateText(loan['rate'] as int)),
                  ]),
                ],
              ),
            ),
            _partHeader(
              context,
              s.loanNextPayment,
              trailing: nextDate == null
                  ? null
                  : Text(
                      _monthYear(context, nextDate),
                      style: glassText(
                        12.5,
                        weight: FontWeight.w500,
                        color: GlassScope.of(context).link,
                      ),
                    ),
            ),
            if (next != null)
              _pane(
                context,
                shine: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.money(
                              (next['principal'] as int) +
                                  (next['interest'] as int),
                            ),
                            style: glassText(14, weight: FontWeight.w600),
                          ),
                        ),
                        _flag(context, '${s.loanDueOn} ${loan['due_day']}'),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _WeekStrip(reference: nextDate!),
                  ],
                ),
              ),
            _partHeader(context, s.loanManage),
            _thinPane(
              context,
              child: Column(
                children: [
                  _cell(
                    context,
                    icon: 'g7261acf90',
                    title: s.loanPaymentSchedule,
                    subtitle: '${unpaid.length} ${s.loanInstalmentsLeft}',
                    chevron: true,
                    onTap: () => _open(
                      LoanSchedulePage(
                        db: widget.db,
                        loanId: widget.loanId,
                        money: widget.money,
                        title: loan['name'] as String,
                        lender: loan['lender'] as String,
                      ),
                    ),
                  ),
                  Divider(
                    height: 1,
                    indent: 49,
                    color: GlassScope.of(context).hairline,
                  ),
                  OutlinedButton(
                    onPressed: () => _open(
                      EditScheduledEmiPage(
                        db: widget.db,
                        loanId: widget.loanId,
                        money: widget.money,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide.none,
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: _cell(
                      context,
                      icon: 'ga13ee92f9',
                      title: s.editScheduledEmi,
                      subtitle: s.loanAdjustUpcoming,
                      chevron: true,
                      tint: const Color(0xFFBCA0FF),
                    ),
                  ),
                  Divider(
                    height: 1,
                    indent: 49,
                    color: GlassScope.of(context).hairline,
                  ),
                  _cell(
                    context,
                    icon: 'gf5ee881c2',
                    title: s.paymentHistory,
                    subtitle: '$paid ${s.loanRecordedPayments}',
                    chevron: true,
                    tint: const Color(0xFF80CEC4),
                    onTap: () => _open(
                      EmiHistoryPage(
                        db: widget.db,
                        money: widget.money,
                        loanId: widget.loanId,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          footer: _primaryAction(
            context,
            text: s.payEmi,
            glyph: 'g34fcf2b4f',
            onPressed: next == null
                ? null
                : () => _open(
                    PayEmiPage(
                      db: widget.db,
                      loan: loan,
                      installment: next,
                      money: widget.money,
                    ),
                  ),
          ),
        );
      },
    );
  }
}

class _RingMeter extends StatelessWidget {
  const _RingMeter({
    required this.value,
    required this.center,
    required this.caption,
  });
  final double value;
  final String center;
  final String caption;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 110,
    child: CustomPaint(
      painter: _RingPainter(
        value: value.clamp(0.0, 1.0),
        color: _skin(context).accent,
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  center,
                  style: glassText(22, weight: FontWeight.w600, spacing: -0.65),
                ),
                Text(
                  caption,
                  style: glassText(
                    11,
                    family: 'Inter',
                    color: GlassScope.of(context).secondaryInk,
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

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.value, required this.color});
  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.064;
    final rect =
        Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = Colors.white.withValues(alpha: 0.10);
    canvas.drawArc(rect, 0, math.pi * 2, false, track);
    if (value <= 0) return;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: math.pi * 1.5,
        colors: [
          color.withValues(alpha: 0.7),
          color,
          color.withValues(alpha: 0.9),
        ],
      ).createShader(rect);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * value, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.color != color;
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.reference});
  final DateTime reference;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final days = [
      for (var offset = -3; offset <= 3; offset++)
        reference.add(Duration(days: offset)),
    ];
    return Row(
      children: [
        for (var i = 0; i < days.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: _WeekSlot(
              date: days[i],
              selected: i == 3,
              weekday: DateFormat.E(locale).format(days[i]),
            ),
          ),
        ],
      ],
    );
  }
}

class _WeekSlot extends StatelessWidget {
  const _WeekSlot({
    required this.date,
    required this.selected,
    required this.weekday,
  });
  final DateTime date;
  final bool selected;
  final String weekday;

  @override
  Widget build(BuildContext context) {
    final skin = _skin(context);
    return Container(
      height: 65,
      decoration: BoxDecoration(
        gradient: selected
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.alphaBlend(
                    Colors.white.withValues(alpha: 0.3),
                    skin.accent,
                  ),
                  skin.accent,
                ],
              )
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0x11FFFFFF), Color(0x0DFFFFFF)],
              ),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.white.withValues(alpha: selected ? 0.19 : 0.106),
        ),
        boxShadow: [
          BoxShadow(
            color: selected
                ? skin.accent.withValues(alpha: 0.17)
                : Colors.black.withValues(alpha: 0.13),
            blurRadius: selected ? 18 : 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                weekday,
                style: glassText(
                  11,
                  family: 'Inter',
                  color: selected
                      ? Colors.white
                      : GlassScope.of(context).light
                      ? GlassScope.of(context).ink
                      : const Color(0xFFD0CBD2),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${date.day}',
                style: glassText(15, weight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 007 - Add loan
// ---------------------------------------------------------------------------

class AddLoanPage extends StatefulWidget {
  const AddLoanPage({super.key, required this.db, required this.money});
  final Ledger db;
  final String Function(int) money;

  @override
  State<AddLoanPage> createState() => _AddLoanPageState();
}

class _AddLoanPageState extends State<AddLoanPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _lender = TextEditingController();
  final _principal = TextEditingController();
  final _rate = TextEditingController(text: '0');
  final _tenure = TextEditingController();
  final _dueDay = TextEditingController(text: '1');
  final _note = TextEditingController();
  final _custom = TextEditingController();
  DateTime _start = DateTime.now();
  bool _existing = true;
  int? _customAmount;
  int? _account;
  List<Map<String, dynamic>> _accounts = [];
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    final rows = await widget.db.rows(
      "SELECT * FROM accounts WHERE archived=0 AND kind!='Credit' ORDER BY preferred DESC,id",
    );
    if (!mounted) return;
    setState(() {
      _accounts = rows;
      _account = rows.isEmpty ? null : rows.first['id'] as int;
    });
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _lender,
      _principal,
      _rate,
      _tenure,
      _dueDay,
      _note,
      _custom,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _reset() {
    setState(() {
      _name.clear();
      _lender.clear();
      _principal.clear();
      _rate.text = '0';
      _tenure.clear();
      _dueDay.text = '1';
      _note.clear();
      _custom.clear();
      _start = DateTime.now();
      _existing = true;
      _customAmount = null;
      _error = null;
    });
  }

  String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? s.fieldRequired : null;

  String? _validateAmount(String? value) {
    if ((value ?? '').trim().isEmpty) return s.fieldRequired;
    try {
      return parsePaise(value!) <= 0 ? s.enterValidAmount : null;
    } on FormatException {
      return s.enterValidAmount;
    }
  }

  String? _validateRate(String? value) {
    if ((value ?? '').trim().isEmpty) return s.fieldRequired;
    try {
      final parsed = parsePaise(value!);
      return parsed < 0 || parsed > 100000 ? s.loanRateValidation : null;
    } on FormatException {
      return s.loanRateValidation;
    }
  }

  String? _validateTenure(String? value) {
    final parsed = int.tryParse((value ?? '').trim());
    return parsed == null || parsed < 1 || parsed > 600
        ? s.loanTermValidation
        : null;
  }

  String? _validateDueDay(String? value) {
    final parsed = int.tryParse((value ?? '').trim());
    return parsed == null || parsed < 1 || parsed > 31
        ? s.loanDayValidation
        : null;
  }

  List<Installment>? get _automatic {
    try {
      return schedule(
        parsePaise(_principal.text.replaceAll(',', '').trim()),
        parsePaise(_rate.text.trim()),
        int.parse(_tenure.text.trim()),
      );
    } on FormatException {
      return null;
    }
  }

  List<Installment>? get _plan {
    final automatic = _automatic;
    if (automatic == null) return null;
    if (_customAmount == null) return automatic;
    try {
      return schedule(
        parsePaise(_principal.text.replaceAll(',', '').trim()),
        parsePaise(_rate.text.trim()),
        int.parse(_tenure.text.trim()),
        customEmi: _customAmount,
      );
    } on FormatException {
      return null;
    }
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    String? prefix,
    String? suffix,
    bool integer = false,
    bool numeric = false,
    String? Function(String?)? validator,
    Widget? icon,
  }) => GlassPanel(
    light: true,
    radius: 17,
    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _faint(context, 12)),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: integer || numeric
              ? TextInputType.numberWithOptions(decimal: !integer)
              : TextInputType.text,
          textCapitalization: integer || numeric
              ? TextCapitalization.none
              : TextCapitalization.sentences,
          cursorColor: GlassScope.of(context).link,
          inputFormatters: integer
              ? [FilteringTextInputFormatter.digitsOnly]
              : null,
          style: glassText(15, weight: FontWeight.w500),
          decoration: GlassInputDecoration(
            prefixText: prefix,
            suffixText: suffix,
            errorMaxLines: 4,
            isDense: true,
            contentPadding: const EdgeInsets.only(top: 4),
          ),
          onChanged: (_) => setState(() => _error = null),
        ),
        ?icon,
      ],
    ),
  );

  Widget _tapField({
    required String label,
    required String value,
    required VoidCallback onTap,
    String? glyph,
  }) => GlassTap(
    label: label,
    onTap: onTap,
    child: GlassPanel(
      light: true,
      radius: 17,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: _faint(context, 12)),
                const SizedBox(height: 4),
                Text(value, style: glassText(15)),
              ],
            ),
          ),
          if (glyph != null)
            GlassGlyph(
              glyph,
              size: 17,
              color: GlassScope.of(context).secondaryInk,
            ),
        ],
      ),
    ),
  );

  Widget _toggleCell({
    required String icon,
    required String title,
    required String subtitle,
    required bool value,
    required VoidCallback? onTap,
    Color? tint,
  }) => GlassTap(
    label: title,
    onTap: onTap,
    selected: value,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 62),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            _iconTile(context, icon, tint: tint),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: glassText(
                      14,
                      weight: FontWeight.w500,
                      spacing: -0.2,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: glassText(
                      12,
                      family: 'Inter',
                      color: GlassScope.of(context).secondaryInk,
                      spacing: -0.1,
                    ),
                  ),
                ],
              ),
            ),
            _Toggle(value: value),
          ],
        ),
      ),
    ),
  );

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (picked != null && mounted) setState(() => _start = picked);
  }

  Future<void> _openCustom() async {
    final automatic = _automatic;
    if (automatic == null) {
      setState(() => _error = s.loanCustomValidation);
      return;
    }
    final chosen = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (_) => CustomEmiPage(
          principal: parsePaise(_principal.text.replaceAll(',', '').trim()),
          rate: parsePaise(_rate.text.trim()),
          months: int.parse(_tenure.text.trim()),
          automatic: automatic.first.principal + automatic.first.interest,
          initial: _customAmount,
          money: widget.money,
        ),
      ),
    );
    if (chosen != null && mounted) {
      setState(() {
        _customAmount = chosen == 0 ? null : chosen;
      });
    }
  }

  Future<void> _save() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    if (_account == null) {
      setState(() => _error = s.loanAccountRequired);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.db.createLoan(
        _name.text,
        _lender.text,
        _account!,
        parsePaise(_principal.text.replaceAll(',', '').trim()),
        parsePaise(_rate.text.trim()),
        int.parse(_tenure.text.trim()),
        _start,
        int.parse(_dueDay.text.trim()),
        _existing,
        _note.text,
        customEmi: _customAmount,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = s.failed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan;
    final accountName = _accounts
        .where((a) => a['id'] == _account)
        .map((a) => a['name'] as String)
        .firstOrNull;
    return _glassPage(
      context,
      title: s.addLoan,
      actionText: s.reset,
      onAction: _reset,
      children: [
        Form(
          key: _formKey,
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _field(s.groupName, _name, validator: _required),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _field(s.lender, _lender, validator: _required),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _field(
                s.principal,
                _principal,
                numeric: true,
                prefix: '₹ ',
                validator: _validateAmount,
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _field(
                      s.rate,
                      _rate,
                      numeric: true,
                      suffix: '%',
                      validator: _validateRate,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _field(
                      s.tenure,
                      _tenure,
                      integer: true,
                      validator: _validateTenure,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _tapField(
                      label: s.loanStartDate,
                      value: _mediumDate(context, _start),
                      glyph: 'g04074fa8a',
                      onTap: _pickDate,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _field(
                      s.dueDay,
                      _dueDay,
                      integer: true,
                      validator: _validateDueDay,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _thinPane(
          context,
          child: Column(
            children: [
              _toggleCell(
                icon: 'geec4ccff7',
                title: s.existing,
                subtitle: s.loanStartedBefore,
                value: _existing,
                onTap: () => setState(() => _existing = !_existing),
              ),
              Divider(
                height: 1,
                indent: 49,
                color: GlassScope.of(context).hairline,
              ),
              _toggleCell(
                icon: 'ga7a8efb3d',
                title: s.customEmi,
                subtitle: _customAmount == null
                    ? s.loanUseFixed
                    : widget.money(_customAmount!),
                tint: const Color(0xFFBCA0FF),
                value: _customAmount != null,
                onTap: _openCustom,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _field(s.noteOptional, _note),
        const SizedBox(height: 12),
        _thinPane(
          context,
          child: _cell(
            context,
            icon: 'gaebcabc89',
            title: s.account,
            subtitle: s.paidFromAccount,
            tint: const Color(0xFF8DBEFF),
            trailing: Text(
              accountName ?? '—',
              style: glassText(14, weight: FontWeight.w600),
            ),
            chevron: true,
            onTap: _accounts.isEmpty
                ? null
                : () async {
                    final picked = await showModalBottomSheet<int>(
                      context: context,
                      backgroundColor: Colors.transparent,
                      builder: (ctx) => _AccountSheet(
                        accounts: _accounts,
                        selected: _account,
                        money: widget.money,
                      ),
                    );
                    if (picked != null) setState(() => _account = picked);
                  },
          ),
        ),
        const SizedBox(height: 14),
        _pane(
          context,
          shine: true,
          child: _kpis(context, [
            (
              s.monthlyEmi,
              plan == null
                  ? '—'
                  : widget.money(plan.first.principal + plan.first.interest),
            ),
            (
              s.totalPayment,
              plan == null
                  ? '—'
                  : widget.money(
                      plan.fold<int>(
                        0,
                        (sum, i) => sum + i.principal + i.interest,
                      ),
                    ),
            ),
          ]),
        ),
        _errorLine(context, _error),
        if (_accounts.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              s.loanAccountRequired,
              style: glassText(
                12.5,
                family: 'Inter',
                color: GlassScope.of(context).negative,
              ),
            ),
          ),
      ],
      footer: _primaryAction(
        context,
        text: _busy ? s.saving : s.save,
        onPressed: _busy || _accounts.isEmpty ? null : _save,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 008 - Custom EMI
// ---------------------------------------------------------------------------

class CustomEmiPage extends StatefulWidget {
  const CustomEmiPage({
    super.key,
    required this.principal,
    required this.rate,
    required this.months,
    required this.automatic,
    required this.money,
    this.initial,
  });
  final int principal, rate, months, automatic;
  final int? initial;
  final String Function(int) money;

  @override
  State<CustomEmiPage> createState() => _CustomEmiPageState();
}

class _CustomEmiPageState extends State<CustomEmiPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  late final TextEditingController _amount;
  late bool _useCustom;

  @override
  void initState() {
    super.initState();
    _useCustom = widget.initial != null;
    _amount = TextEditingController(
      text: _plainAmount(widget.initial ?? widget.automatic),
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  List<Installment>? get _plan {
    try {
      return schedule(
        widget.principal,
        widget.rate,
        widget.months,
        customEmi: _useCustom
            ? parsePaise(_amount.text.replaceAll(',', '').trim())
            : null,
      );
    } on FormatException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan;
    return _glassPage(
      context,
      title: s.customEmi,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Column(
            children: [
              Text(s.loanMonthlyInstalment, style: _faint(context, 14)),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    '₹',
                    style: glassText(30, family: 'Inter', spacing: -0.8),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: TextField(
                      controller: _amount,
                      enabled: _useCustom,
                      textAlign: TextAlign.center,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                      ],
                      onChanged: (_) => setState(() {}),
                      style: glassText(
                        41,
                        weight: FontWeight.w600,
                        spacing: -1.9,
                      ),
                      decoration: const GlassInputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                '${s.automaticEmi} · ${widget.money(widget.automatic)}',
                style: _faint(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _thinPane(
          context,
          child: _SwitchCell(
            icon: 'ga7a8efb3d',
            title: s.loanUseCustom,
            value: _useCustom,
            onTap: () => setState(() => _useCustom = !_useCustom),
          ),
        ),
        _partHeader(context, s.loanRevisedPlan),
        _thinPane(
          context,
          child: Column(
            children: [
              _valueRow(context, s.principal, widget.money(widget.principal)),
              _valueRow(
                context,
                s.loanInterestRate,
                _rateText(widget.rate),
                divider: true,
              ),
              _valueRow(
                context,
                s.loanInstalments,
                plan == null ? '—' : '${plan.length} ${s.monthsShort}',
                divider: true,
              ),
              _valueRow(
                context,
                s.loanLastPayment,
                plan == null
                    ? '—'
                    : widget.money(plan.last.principal + plan.last.interest),
                divider: true,
              ),
              _valueRow(
                context,
                s.totalPayment,
                plan == null
                    ? '—'
                    : widget.money(
                        plan.fold<int>(
                          0,
                          (sum, i) => sum + i.principal + i.interest,
                        ),
                      ),
                divider: true,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 0),
          child: Text(
            s.loanCustomTip,
            style: glassText(
              12.5,
              family: 'Inter',
              color: GlassScope.of(context).secondaryInk,
              spacing: 0.01,
            ),
          ),
        ),
      ],
      footer: _primaryAction(
        context,
        text: s.loanUseThisAmount,
        onPressed: plan == null
            ? null
            : () => Navigator.pop(
                context,
                _useCustom
                    ? parsePaise(_amount.text.replaceAll(',', '').trim())
                    : 0,
              ),
      ),
    );
  }
}

class _SwitchCell extends StatelessWidget {
  const _SwitchCell({
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
  });
  final String icon, title;
  final bool value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GlassTap(
    label: title,
    onTap: onTap,
    selected: value,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 62),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            _iconTile(context, icon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: glassText(
                      14,
                      weight: FontWeight.w500,
                      spacing: -0.2,
                    ),
                  ),
                ],
              ),
            ),
            _Toggle(value: value),
          ],
        ),
      ),
    ),
  );
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.value});
  final bool value;

  @override
  Widget build(BuildContext context) {
    final skin = _skin(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 42,
      height: 25,
      padding: const EdgeInsets.all(3),
      alignment: value ? Alignment.centerRight : Alignment.centerLeft,
      decoration: BoxDecoration(
        gradient: value
            ? LinearGradient(
                colors: [
                  Color.alphaBlend(
                    Colors.white.withValues(alpha: 0.3),
                    skin.accent,
                  ),
                  skin.accent,
                ],
              )
            : null,
        color: value ? null : GlassScope.of(context).ink.withValues(alpha: .2),
        borderRadius: BorderRadius.circular(30),
        boxShadow: value
            ? [
                BoxShadow(
                  color: skin.accent.withValues(alpha: 0.17),
                  blurRadius: 18,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Container(
        width: 19,
        height: 19,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 009 - EMI schedule
// ---------------------------------------------------------------------------

class LoanSchedulePage extends StatefulWidget {
  const LoanSchedulePage({
    super.key,
    required this.db,
    required this.loanId,
    required this.money,
    required this.title,
    this.lender,
  });
  final Ledger db;
  final int loanId;
  final String Function(int) money;
  final String title;
  final String? lender;

  @override
  State<LoanSchedulePage> createState() => _LoanSchedulePageState();
}

class _LoanSchedulePageState extends State<LoanSchedulePage> {
  AppLocalizations get s => AppLocalizations.of(context);
  late Future<(Map<String, dynamic>, List<Map<String, dynamic>>)> _rows;

  Future<(Map<String, dynamic>, List<Map<String, dynamic>>)> _load() async {
    final loan = (await widget.db.query('SELECT * FROM loans WHERE id=?', [
      widget.loanId,
    ])).single;
    final installments = await widget.db.query(
      'SELECT * FROM installments WHERE loan=? ORDER BY number',
      [widget.loanId],
    );
    return (loan, installments);
  }

  @override
  void initState() {
    super.initState();
    _rows = _load();
  }

  void _reload() {
    if (mounted) {
      setState(() {
        _rows = _load();
      });
    }
  }

  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _rows,
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (snapshot.hasError) {
          return _glassPage(
            context,
            title: s.loanScheduleTitle,
            children: [Text(s.failed, style: _body(context))],
          );
        }
        if (data == null) {
          return _glassPage(
            context,
            title: s.loanScheduleTitle,
            children: const [LinearProgressIndicator()],
          );
        }
        final (loan, installments) = data;
        final paid = installments.where((i) => i['paid'] != null).length;
        final unpaid = installments.where((i) => i['paid'] == null).toList();
        final remaining = unpaid.fold<int>(
          0,
          (sum, i) => sum + (i['principal'] as int),
        );
        final progress = installments.isEmpty
            ? 0.0
            : paid / installments.length;
        final firstMonth = installments.isEmpty
            ? null
            : _stampDate(installments.first['due']);
        final lastMonth = installments.isEmpty
            ? null
            : _stampDate(installments.last['due']);
        return _glassPage(
          context,
          title: s.loanScheduleTitle,
          actionGlyph: 'gf5ee881c2',
          actionLabel: s.paymentHistory,
          onAction: () => _open(
            EmiHistoryPage(
              db: widget.db,
              money: widget.money,
              loanId: widget.loanId,
            ),
          ),
          children: [
            _pane(
              context,
              shine: true,
              child: Column(
                children: [
                  Row(
                    children: [
                      _iconTile(context, 'g1ed5bd1a6'),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              loan['name'] as String,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: glassText(15, weight: FontWeight.w600),
                            ),
                            Text(
                              loan['lender'] as String,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: glassText(
                                12,
                                family: 'Inter',
                                color: GlassScope.of(context).secondaryInk,
                                spacing: -0.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _flag(
                        context,
                        '$paid / ${installments.length} '
                        '${s.loanPaidWord}',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      height: 6,
                      child: Row(
                        children: [
                          if (progress > 0)
                            Expanded(
                              flex: (progress * 1000).round().clamp(1, 1000),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      _skin(context).accent,
                                      GlassScope.of(context).link,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          if (progress < 1)
                            Expanded(
                              flex: ((1 - progress) * 1000).round().clamp(
                                1,
                                1000,
                              ),
                              child: const ColoredBox(color: Color(0x1AFFFFFF)),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (firstMonth != null && lastMonth != null)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _monthYear(context, firstMonth),
                            style: _faint(context, 12),
                          ),
                        ),
                        Text(
                          _monthYear(context, lastMonth),
                          style: _faint(context, 12),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            _partHeader(
              context,
              s.loanUpcoming,
              trailing: Text(
                '${widget.money(remaining)} ${s.remaining.toLowerCase()}',
                style: glassText(
                  12.5,
                  weight: FontWeight.w500,
                  color: GlassScope.of(context).link,
                ),
              ),
            ),
            _thinPane(
              context,
              child: unpaid.isEmpty
                  ? _cell(
                      context,
                      icon: 'g38e28494f',
                      title: s.installmentPaid,
                      tint: const Color(0xFF80CEC4),
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < unpaid.length; i++) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              indent: 49,
                              color: GlassScope.of(context).hairline,
                            ),
                          _cell(
                            context,
                            icon: 'g7261acf90',
                            title: _mediumDate(
                              context,
                              _stampDate(unpaid[i]['due']),
                            ),
                            subtitle:
                                '${s.emi} ${unpaid[i]['number']} / '
                                '${installments.length}',
                            tint: i == 0
                                ? _skin(context).accent
                                : GlassScope.of(context).link,
                            trailing: Text(
                              widget.money(
                                (unpaid[i]['principal'] as int) +
                                    (unpaid[i]['interest'] as int),
                              ),
                              style: _amountStyle(14),
                            ),
                            onTap: () => _open(
                              i == 0
                                  ? PayEmiPage(
                                      db: widget.db,
                                      loan: loan,
                                      installment: unpaid[i],
                                      money: widget.money,
                                    )
                                  : EditScheduledEmiPage(
                                      db: widget.db,
                                      loanId: widget.loanId,
                                      money: widget.money,
                                    ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
          footer: _primaryAction(
            context,
            text: s.loanEditFuture,
            glyph: 'ge34180ca8',
            onPressed: unpaid.isEmpty
                ? null
                : () => _open(
                    EditScheduledEmiPage(
                      db: widget.db,
                      loanId: widget.loanId,
                      money: widget.money,
                    ),
                  ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// 010 - Edit scheduled EMI
// ---------------------------------------------------------------------------

class EditScheduledEmiPage extends StatefulWidget {
  const EditScheduledEmiPage({
    super.key,
    required this.db,
    required this.loanId,
    required this.money,
  });
  final Ledger db;
  final int loanId;
  final String Function(int) money;

  @override
  State<EditScheduledEmiPage> createState() => _EditScheduledEmiPageState();
}

class _EditScheduledEmiPageState extends State<EditScheduledEmiPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  late Future<(Map<String, dynamic>, List<Map<String, dynamic>>, int)> _rows;
  final _amount = TextEditingController();
  bool _initialised = false;
  bool _busy = false;
  String? _error;

  Future<(Map<String, dynamic>, List<Map<String, dynamic>>, int)>
  _load() async {
    final loan = (await widget.db.query('SELECT * FROM loans WHERE id=?', [
      widget.loanId,
    ])).single;
    final unpaid = await widget.db.query(
      'SELECT * FROM installments WHERE loan=? AND paid IS NULL ORDER BY number',
      [widget.loanId],
    );
    final paid = (await widget.db.query(
      'SELECT COUNT(*) n FROM installments WHERE loan=? AND paid IS NOT NULL',
      [widget.loanId],
    )).single;
    return (loan, unpaid, (paid['n'] as num).toInt());
  }

  @override
  void initState() {
    super.initState();
    _rows = _load();
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  int _remaining(List<Map<String, dynamic>> unpaid) =>
      unpaid.fold<int>(0, (sum, row) => sum + (row['principal'] as int));

  List<Installment>? _preview(
    Map<String, dynamic> loan,
    List<Map<String, dynamic>> unpaid,
  ) {
    try {
      return schedule(
        _remaining(unpaid),
        loan['rate'] as int,
        unpaid.length,
        customEmi: parsePaise(_amount.text.replaceAll(',', '').trim()),
      );
    } on FormatException {
      return null;
    }
  }

  Future<void> _save(
    Map<String, dynamic> loan,
    List<Map<String, dynamic>> unpaid,
  ) async {
    if (_busy) return;
    final plan = _preview(loan, unpaid);
    if (plan == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.db.updateScheduledEmi(
        widget.loanId,
        parsePaise(_amount.text.replaceAll(',', '').trim()),
        expectedNextNumber: unpaid.first['number'] as int,
        expectedRemaining: _remaining(unpaid),
        expectedNextAmount:
            (unpaid.first['principal'] as int) +
            (unpaid.first['interest'] as int),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = s.scheduleChangedError;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _rows,
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (snapshot.hasError) {
          return _glassPage(
            context,
            title: s.editScheduledEmi,
            children: [Text(s.failed, style: _body(context))],
          );
        }
        if (data == null) {
          return _glassPage(
            context,
            title: s.editScheduledEmi,
            children: const [LinearProgressIndicator()],
          );
        }
        final (loan, unpaid, paidCount) = data;
        if (unpaid.isEmpty) {
          return _glassPage(
            context,
            title: s.editScheduledEmi,
            children: [
              _pane(
                context,
                child: Text(s.installmentPaid, style: _body(context)),
              ),
            ],
          );
        }
        final next = unpaid.first;
        final remaining = _remaining(unpaid);
        if (!_initialised) {
          _initialised = true;
          _amount.text = _plainAmount(
            (next['principal'] as int) + (next['interest'] as int),
          );
        }
        final plan = _preview(loan, unpaid);
        final following = plan == null
            ? <Installment>[]
            : plan.skip(1).toList();
        final followingEach = following.isEmpty
            ? '—'
            : following.map((i) => i.principal + i.interest).toSet().length == 1
            ? widget.money(following.first.principal + following.first.interest)
            : widget.money(
                following.fold<int>(
                      0,
                      (a, b) => a + b.principal + b.interest,
                    ) ~/
                    following.length,
              );
        return _glassPage(
          context,
          title: s.editScheduledEmi,
          children: [
            _pane(
              context,
              shine: true,
              child: Column(
                children: [
                  Row(
                    children: [
                      _iconTile(context, 'g7261acf90'),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _longDate(context, _stampDate(next['due'])),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: glassText(15, weight: FontWeight.w600),
                            ),
                            Text(
                              '${loan['name']} · ${s.emi} ${next['number']}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: glassText(
                                12,
                                family: 'Inter',
                                color: GlassScope.of(context).secondaryInk,
                                spacing: -0.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _flag(context, s.pending),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 15),
                    child: Divider(
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.075),
                    ),
                  ),
                  _kpis(context, [
                    (
                      s.loanCurrentEmi,
                      widget.money(
                        (next['principal'] as int) + (next['interest'] as int),
                      ),
                    ),
                    (s.loanPrincipalLeft, widget.money(remaining)),
                  ]),
                ],
              ),
            ),
            _partHeader(context, s.loanNewPayment),
            GlassPanel(
              light: true,
              radius: 17,
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.loanInstalmentAmount, style: _faint(context, 12)),
                  TextField(
                    key: const ValueKey('scheduled-emi-input'),
                    controller: _amount,
                    enabled: !_busy,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() => _error = null),
                    style: glassText(15),
                    decoration: GlassInputDecoration(
                      prefixText: '₹ ',
                      isDense: true,
                      contentPadding: const EdgeInsets.only(top: 4),
                      errorText: plan == null ? s.loanCustomValidation : null,
                      errorMaxLines: 4,
                    ),
                  ),
                ],
              ),
            ),
            _partHeader(context, s.loanApplyTo),
            _thinPane(
              context,
              child: Column(
                children: [
                  Opacity(
                    opacity: 0.45,
                    child: SizedBox(
                      height: 62,
                      child: Row(
                        children: [
                          _iconTile(context, 'g04074fa8a'),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              s.loanThisOnly,
                              style: glassText(14, weight: FontWeight.w500),
                            ),
                          ),
                          const _Radio(selected: false),
                        ],
                      ),
                    ),
                  ),
                  Divider(
                    height: 1,
                    indent: 49,
                    color: GlassScope.of(context).hairline,
                  ),
                  SizedBox(
                    height: 62,
                    child: Row(
                      children: [
                        _iconTile(context, 'g7261acf90'),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            s.loanAllFuture,
                            style: glassText(14, weight: FontWeight.w500),
                          ),
                        ),
                        const _Radio(selected: true),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _partHeader(context, s.loanUpdatedSchedule),
            _thinPane(
              context,
              child: Column(
                children: [
                  _valueRow(
                    context,
                    s.loanNextInstalment,
                    plan == null
                        ? '—'
                        : widget.money(
                            plan.first.principal + plan.first.interest,
                          ),
                  ),
                  _valueRow(
                    context,
                    '${s.loanFollowing} ${following.length}',
                    '$followingEach ${s.loanEach}',
                    divider: true,
                  ),
                  _valueRow(
                    context,
                    s.loanFinalPayment,
                    plan == null
                        ? '—'
                        : widget.money(
                            plan.last.principal + plan.last.interest,
                          ),
                    divider: true,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 14, 4, 0),
              child: Text(
                s.loanCompletedStay(paidCount),
                style: glassText(
                  12.5,
                  family: 'Inter',
                  color: GlassScope.of(context).secondaryInk,
                ),
              ),
            ),
            _errorLine(context, _error),
          ],
          footer: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _primaryAction(
                context,
                text: s.save,
                onPressed: _busy || plan == null
                    ? null
                    : () => _save(loan, unpaid),
              ),
              TextButton(
                onPressed: _busy ? null : () => Navigator.pop(context, false),
                child: Text(
                  s.cancel,
                  style: glassText(
                    13.5,
                    weight: FontWeight.w500,
                    color: GlassScope.of(context).secondaryInk,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.selected});
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final skin = _skin(context);
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: selected
            ? LinearGradient(
                colors: [
                  Color.alphaBlend(
                    Colors.white.withValues(alpha: 0.3),
                    skin.accent,
                  ),
                  skin.accent,
                ],
              )
            : null,
        border: Border.all(
          color: selected
              ? Colors.white.withValues(alpha: 0.19)
              : Colors.white.withValues(alpha: 0.36),
        ),
      ),
      child: selected
          ? const Center(
              child: GlassGlyph('g38e28494f', size: 14, color: Colors.white),
            )
          : null,
    );
  }
}

// ---------------------------------------------------------------------------
// 011 - Pay EMI
// ---------------------------------------------------------------------------

class PayEmiPage extends StatefulWidget {
  const PayEmiPage({
    super.key,
    required this.db,
    required this.loan,
    required this.installment,
    required this.money,
  });
  final Ledger db;
  final Map<String, dynamic> loan;
  final Map<String, dynamic> installment;
  final String Function(int) money;

  @override
  State<PayEmiPage> createState() => _PayEmiPageState();
}

class _PayEmiPageState extends State<PayEmiPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  final _note = TextEditingController();
  List<Map<String, dynamic>> _accounts = [];
  int? _account;
  DateTime _date = DateTime.now();
  bool _busy = false;
  String? _error;

  int get _amount =>
      (widget.installment['principal'] as int) +
      (widget.installment['interest'] as int);

  Map<String, dynamic>? get _selected =>
      _accounts.where((a) => a['id'] == _account).firstOrNull;

  int get _balance => (_selected?['balance'] as num?)?.toInt() ?? 0;

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    final rows = await widget.db.accountBalances(DateTime.now());
    if (!mounted) return;
    final usable = rows
        .where((a) => a['archived'] == 0 && a['kind'] != 'Credit')
        .toList();
    setState(() {
      _accounts = usable;
      _account = usable.isEmpty ? null : usable.first['id'] as int;
    });
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _editNote() async {
    final controller = TextEditingController(text: _note.text);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.note),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 120,
          decoration: InputDecoration(hintText: s.addNote),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.close)),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: Text(s.save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null && mounted) setState(() => _note.text = result);
  }

  Future<void> _record() async {
    if (_busy || _account == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.db.payInstallment(
        widget.loan['id'] as int,
        widget.installment['number'] as int,
        _account!,
        _date,
        note: _note.text,
      );
      if (!mounted) return;
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => EmiRecordedPage(
            db: widget.db,
            loan: widget.loan,
            installment: widget.installment,
            amount: _amount,
            principal: widget.installment['principal'] as int,
            interest: widget.installment['interest'] as int,
            paidDate: _date,
            accountName: _selected?['name'] as String? ?? '',
            money: widget.money,
          ),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = s.failed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final amountText = rupees(_amount).replaceFirst('₹', '');
    final dot = amountText.lastIndexOf('.');
    final due = _stampDate(widget.installment['due']);
    final months = widget.loan['months'] as int;
    return _glassPage(
      context,
      title: s.loanRecordEmi,
      actionGlyph: 'g6735543af',
      actionLabel: s.close,
      onAction: () => Navigator.pop(context),
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Column(
            children: [
              Text(s.loanScheduledPayment, style: _faint(context, 14)),
              const SizedBox(height: 2),
              GlassAmount(
                whole: amountText.substring(0, dot),
                fraction: amountText.substring(dot),
                spoken: widget.money(_amount),
              ),
              Text(
                '${widget.loan['name']} · ${widget.installment['number']} / $months',
                style: _faint(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _pane(
          context,
          shine: true,
          child: Column(
            children: [
              Row(
                children: [
                  _iconTile(context, 'g1ed5bd1a6'),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.loan['name'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: glassText(15, weight: FontWeight.w600),
                        ),
                        Text(
                          widget.loan['lender'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: glassText(
                            12,
                            family: 'Inter',
                            color: GlassScope.of(context).secondaryInk,
                            spacing: -0.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _flag(context, _mediumDate(context, due)),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 15),
                child: Divider(
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.075),
                ),
              ),
              _kpis(context, [
                (
                  s.principal,
                  widget.money(widget.installment['principal'] as int),
                ),
                (
                  s.interest,
                  widget.money(widget.installment['interest'] as int),
                ),
              ]),
            ],
          ),
        ),
        _partHeader(context, s.loanPaymentDetails),
        _thinPane(
          context,
          child: Column(
            children: [
              _cell(
                context,
                icon: 'gaebcabc89',
                title: s.loanPaidFrom,
                subtitle: '${widget.money(_balance)} ${s.loanAvailable}',
                tint: const Color(0xFF8DBEFF),
                trailing: Text(
                  '${_selected?['name'] ?? '—'}  ›',
                  style: glassText(14, weight: FontWeight.w600, spacing: -0.28),
                ),
                onTap: _accounts.isEmpty
                    ? null
                    : () async {
                        final picked = await showModalBottomSheet<int>(
                          context: context,
                          backgroundColor: Colors.transparent,
                          builder: (ctx) => _AccountSheet(
                            accounts: _accounts,
                            selected: _account,
                            money: widget.money,
                          ),
                        );
                        if (picked != null) setState(() => _account = picked);
                      },
              ),
              Divider(
                height: 1,
                indent: 49,
                color: GlassScope.of(context).hairline,
              ),
              _cell(
                context,
                icon: 'g04074fa8a',
                title: s.loanPaymentDate,
                trailing: Text(
                  _mediumDate(context, _date),
                  style: glassText(14, weight: FontWeight.w600, spacing: -0.28),
                ),
                onTap: _pickDate,
              ),
              Divider(
                height: 1,
                indent: 49,
                color: GlassScope.of(context).hairline,
              ),
              _cell(
                context,
                icon: 'gc0b6fbb8d',
                title: s.note,
                trailing: Text(
                  _note.text.isEmpty ? s.addNote : _note.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _note.text.isEmpty
                      ? _faint(context)
                      : glassText(12.5, weight: FontWeight.w500),
                ),
                onTap: _editNote,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _pane(
          context,
          child: Row(
            children: [
              Expanded(child: Text(s.loanBalanceAfter, style: _faint(context))),
              Text(
                widget.money(_balance - _amount),
                style: glassText(14, weight: FontWeight.w600),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 26, 4, 0),
          child: Text(
            s.loanPayTip,
            textAlign: TextAlign.center,
            style: glassText(
              12.5,
              family: 'Inter',
              color: GlassScope.of(context).secondaryInk,
              spacing: 0.01,
            ),
          ),
        ),
        _errorLine(context, _error),
      ],
      footer: _primaryAction(
        context,
        text: _busy ? s.saving : s.save,
        trailing: widget.money(_amount),
        onPressed: _busy || _account == null ? null : _record,
      ),
    );
  }
}

class _AccountSheet extends StatelessWidget {
  const _AccountSheet({
    required this.accounts,
    required this.selected,
    required this.money,
  });
  final List<Map<String, dynamic>> accounts;
  final int? selected;
  final String Function(int) money;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: GlassPanel(
          light: true,
          radius: 23,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 16, 2, 8),
                child: Text(
                  s.account,
                  style: glassText(16, weight: FontWeight.w600),
                ),
              ),
              for (var i = 0; i < accounts.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 49,
                    color: GlassScope.of(context).hairline,
                  ),
                _cell(
                  context,
                  icon: 'gaebcabc89',
                  title: accounts[i]['name'] as String,
                  subtitle:
                      '${money((accounts[i]['balance'] as num?)?.toInt() ?? 0)} '
                      '${s.loanAvailable}',
                  tint: const Color(0xFF8DBEFF),
                  trailing: accounts[i]['id'] == selected
                      ? const GlassGlyph(
                          'g38e28494f',
                          size: 18,
                          color: Colors.white,
                        )
                      : null,
                  onTap: () => Navigator.pop(context, accounts[i]['id'] as int),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 012 - EMI recorded
// ---------------------------------------------------------------------------

class EmiRecordedPage extends StatefulWidget {
  const EmiRecordedPage({
    super.key,
    required this.db,
    required this.loan,
    required this.installment,
    required this.amount,
    required this.principal,
    required this.interest,
    required this.paidDate,
    required this.accountName,
    required this.money,
  });
  final Ledger db;
  final Map<String, dynamic> loan;
  final Map<String, dynamic> installment;
  final int amount, principal, interest;
  final DateTime paidDate;
  final String accountName;
  final String Function(int) money;

  @override
  State<EmiRecordedPage> createState() => _EmiRecordedPageState();
}

class _EmiRecordedPageState extends State<EmiRecordedPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  late Future<(int, int?)> _after;

  Future<(int, int?)> _load() async {
    final unpaid = await widget.db.query(
      'SELECT * FROM installments WHERE loan=? AND paid IS NULL ORDER BY number',
      [widget.loan['id']],
    );
    final remaining = unpaid.fold<int>(
      0,
      (sum, row) => sum + (row['principal'] as int),
    );
    return (remaining, unpaid.isEmpty ? null : unpaid.first['due'] as int?);
  }

  @override
  void initState() {
    super.initState();
    _after = _load();
  }

  @override
  Widget build(BuildContext context) {
    final skin = _skin(context);
    final months = widget.loan['months'] as int;
    final amountText = rupees(widget.amount).replaceFirst('₹', '');
    final dot = amountText.lastIndexOf('.');
    return _glassPage(
      context,
      title: s.loanPaymentDetails,
      actionGlyph: 'g6735543af',
      actionLabel: s.close,
      onAction: () => Navigator.pop(context, true),
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 6),
          child: Column(
            children: [
              SizedBox(
                height: 140,
                child: Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 138,
                        height: 138,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.05),
                          ),
                        ),
                      ),
                      Container(
                        width: 108,
                        height: 108,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.07),
                          ),
                        ),
                      ),
                      Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color.alphaBlend(
                                Colors.white.withValues(alpha: 0.35),
                                skin.accent,
                              ),
                              skin.accent.withValues(alpha: 0.55),
                            ],
                          ),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: skin.accent.withValues(alpha: 0.25),
                              blurRadius: 21,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: GlassGlyph(
                            'g6fa3ea370',
                            size: 35,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Text(
                s.loanEmiRecorded,
                textAlign: TextAlign.center,
                style: glassText(25, weight: FontWeight.w600, spacing: -0.8),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.loan['name']} · ${s.emi} '
                '${widget.installment['number']} / $months',
                textAlign: TextAlign.center,
                style: _faint(context, 13.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _pane(
          context,
          shine: true,
          child: Column(
            children: [
              GlassAmount(
                whole: amountText.substring(0, dot),
                fraction: amountText.substring(dot),
                spoken: widget.money(widget.amount),
              ),
              const SizedBox(height: 8),
              _flag(
                context,
                '${s.installmentPaid} · ${_mediumDate(context, widget.paidDate)}',
                good: true,
              ),
              Padding(
                padding: const EdgeInsets.only(top: 15),
                child: Divider(
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.075),
                ),
              ),
              FutureBuilder(
                future: _after,
                builder: (context, snapshot) {
                  final remaining = snapshot.data?.$1;
                  final next = snapshot.data?.$2;
                  return _kpis(context, [
                    (
                      s.loanRemainingLoan,
                      remaining == null ? '—' : widget.money(remaining),
                    ),
                    (
                      s.loanNextPayment,
                      next == null
                          ? s.installmentPaid
                          : _mediumDate(context, _stampDate(next)),
                    ),
                  ]);
                },
              ),
            ],
          ),
        ),
        _partHeader(context, s.loanPaymentSummary),
        _thinPane(
          context,
          child: Column(
            children: [
              _valueRow(context, s.loanPaidFrom, widget.accountName),
              _valueRow(
                context,
                s.loanScheduledDate,
                _mediumDate(context, _stampDate(widget.installment['due'])),
                divider: true,
              ),
              _valueRow(
                context,
                s.loanPrincipalRepaid,
                widget.money(widget.principal),
                divider: true,
              ),
              _valueRow(
                context,
                s.loanInterestPaid,
                widget.money(widget.interest),
                divider: true,
              ),
            ],
          ),
        ),
      ],
      footer: _primaryAction(
        context,
        text: s.done,
        onPressed: () => Navigator.pop(context, true),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 013 - EMI history
// ---------------------------------------------------------------------------

class EmiHistoryPage extends StatefulWidget {
  const EmiHistoryPage({
    super.key,
    required this.db,
    required this.money,
    this.loanId,
  });
  final Ledger db;
  final String Function(int) money;
  final int? loanId;

  @override
  State<EmiHistoryPage> createState() => _EmiHistoryPageState();
}

class _EmiHistoryPageState extends State<EmiHistoryPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  late Future<List<Map<String, dynamic>>> _rows;

  Future<List<Map<String, dynamic>>> _load() => widget.db.rows(
    'SELECT i.*, l.name AS loan_name, l.lender FROM installments i '
    'JOIN loans l ON l.id=i.loan WHERE i.paid IS NOT NULL '
    '${widget.loanId == null ? '' : 'AND i.loan=${widget.loanId} '}'
    'ORDER BY i.paid DESC',
  );

  @override
  void initState() {
    super.initState();
    _rows = _load();
  }

  Future<int> _remaining() async {
    final row = (await widget.db.rows(
      'SELECT COALESCE(SUM(principal),0) n FROM installments '
      'WHERE paid IS NULL '
      '${widget.loanId == null ? '' : 'AND loan=${widget.loanId}'}',
    )).single;
    return (row['n'] as num).toInt();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _rows,
      builder: (context, snapshot) {
        final rows = snapshot.data;
        if (snapshot.hasError) {
          return _glassPage(
            context,
            title: s.paymentHistory,
            children: [Text(s.failed, style: _body(context))],
          );
        }
        if (rows == null) {
          return _glassPage(
            context,
            title: s.paymentHistory,
            children: const [LinearProgressIndicator()],
          );
        }
        return _build(context, rows);
      },
    );
  }

  Widget _build(BuildContext context, List<Map<String, dynamic>> rows) {
    final totalPaid = rows.fold<int>(
      0,
      (sum, row) => sum + (row['principal'] as int) + (row['interest'] as int),
    );
    final principalPaid = rows.fold<int>(
      0,
      (sum, row) => sum + (row['principal'] as int),
    );
    final name = rows.isEmpty
        ? s.loans
        : widget.loanId == null
        ? s.loans
        : rows.first['loan_name'] as String;
    final byYear = <int, List<Map<String, dynamic>>>{};
    for (final row in rows) {
      final year = _stampDate(row['paid']).year;
      byYear.putIfAbsent(year, () => []).add(row);
    }
    return FutureBuilder(
      future: _remaining(),
      builder: (context, remainingSnapshot) {
        final remaining = remainingSnapshot.data ?? 0;
        final base = principalPaid + remaining;
        final progress = base == 0 ? 0.0 : principalPaid / base;
        return _glassPage(
          context,
          title: s.paymentHistory,
          children: [
            _pane(
              context,
              shine: true,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$name · ${s.loanTotalPaid}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _faint(context),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            widget.money(totalPaid),
                            style: glassText(
                              28,
                              weight: FontWeight.w600,
                              spacing: -1,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${rows.length} ${s.loanPaymentsCount}',
                          style: _faint(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  _RingMeter(
                    value: progress,
                    center: '${(progress * 100).round()}%',
                    caption: s.loanComplete,
                  ),
                ],
              ),
            ),
            for (final entry in byYear.entries) ...[
              _partHeader(
                context,
                '${entry.key}',
                trailing:
                    entry.value.map((row) => row['lender']).toSet().length == 1
                    ? Text(
                        entry.value.first['lender'] as String,
                        style: glassText(
                          12.5,
                          weight: FontWeight.w500,
                          color: GlassScope.of(context).link,
                        ),
                      )
                    : null,
              ),
              _thinPane(
                context,
                child: Column(
                  children: [
                    for (var i = 0; i < entry.value.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          indent: 49,
                          color: GlassScope.of(context).hairline,
                        ),
                      _cell(
                        context,
                        icon: 'g38e28494f',
                        title: _mediumDate(
                          context,
                          _stampDate(entry.value[i]['paid']),
                        ),
                        subtitle: '${s.emi} ${entry.value[i]['number']}',
                        tint: const Color(0xFF80CEC4),
                        trailing: Text(
                          widget.money(
                            (entry.value[i]['principal'] as int) +
                                (entry.value[i]['interest'] as int),
                          ),
                          style: glassText(
                            14,
                            color: const Color(0xFF77E6B6),
                            spacing: -0.18,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 14, 4, 0),
              child: Text(
                s.loanHistoryTip,
                style: glassText(
                  12.5,
                  family: 'Inter',
                  color: GlassScope.of(context).secondaryInk,
                  spacing: 0.01,
                ),
              ),
            ),
          ],
          footer: _primaryAction(
            context,
            text: s.loanViewSchedule,
            glyph: 'g7261acf90',
            onPressed: rows.isEmpty
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LoanSchedulePage(
                        db: widget.db,
                        loanId: rows.first['loan'] as int,
                        money: widget.money,
                        title: rows.first['loan_name'] as String,
                        lender: rows.first['lender'] as String,
                      ),
                    ),
                  ),
          ),
        );
      },
    );
  }
}
