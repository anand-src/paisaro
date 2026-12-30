import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import '../core/database.dart';
import '../l10n/app_localizations.dart';
import '../l10n/reports_text.dart';
import 'account_widgets.dart';
import 'design.dart';
import 'report_data.dart';
import 'report_period.dart';

typedef ReportData = ({
  ReportSnapshot current,
  List<Map<String, dynamic>> trend,
});

class Reports extends StatefulWidget {
  final Ledger db;
  final List<Map<String, dynamic>> accounts;
  final String Function(int) money;
  final String Function(String) category;
  final int revision;
  final bool embedded;
  final VoidCallback? onBack;

  /// Clock for period selection; production uses the local device clock.
  /// Tests inject a fixed local time so "today" is deterministic.
  final DateTime Function()? clock;
  const Reports({
    super.key,
    required this.db,
    required this.accounts,
    required this.money,
    required this.category,
    this.revision = 0,
    this.embedded = false,
    this.onBack,
    this.clock,
  });
  @override
  State<Reports> createState() => _ReportsState();
}

class _ReportsState extends State<Reports> with WidgetsBindingObserver {
  late ReportPeriod period;

  /// True while the selected period is the one containing today. Chip taps
  /// always recenter on today; arrows move away and clear this until they
  /// step back into the current period. Day rollover/resume recenters only
  /// while this is set, preserving intentionally browsed history.
  bool followCurrent = true;
  String kind = 'expense';
  int? account;
  bool lines = false;
  late Future<ReportData> records;
  Timer? _rollover;
  bool get hidden => widget.money(0) == '••••';

  String get group => period.group;
  DateTimeRange get range => period.range;

  DateTime _clock() => widget.clock?.call() ?? DateTime.now();

  int? get activeAccount =>
      widget.accounts.any((a) => a['id'] == account) ? account : null;

  bool get _atCurrentPeriod =>
      period.sameStart(ReportPeriod.containing(group, _clock()));

  Future<ReportData> load() async {
    final selected = period;
    final selectedAccount = activeAccount;
    final db = widget.db;
    final current = await loadReportSnapshot(
      db,
      selected.group,
      selected.start,
      selected.endExclusive,
      account: selectedAccount,
    );
    final trend = await db.report(
      selected.group,
      selected.offset(-5).start,
      selected.endExclusive,
      account: selectedAccount,
    );
    return (current: current, trend: _fillTrend(selected, trend));
  }

  /// Keep empty calendar periods so the chart never drops a zero bucket.
  /// The six buckets end at the selected period; older buckets are shown
  /// separately and are never merged into the selected period's totals.
  List<Map<String, dynamic>> _fillTrend(
    ReportPeriod selected,
    List<Map<String, dynamic>> rows,
  ) {
    final byBucket = {for (final row in rows) row['bucket']: row};
    return [
      for (var i = 5; i >= 0; i--)
        () {
          final key = selected.offset(-i).bucketKey;
          return byBucket[key] ?? {'bucket': key, 'income': 0, 'expense': 0};
        }(),
    ];
  }

  void reload() {
    final next = load();
    setState(() {
      records = next;
    });
  }

  @override
  void didUpdateWidget(covariant Reports old) {
    super.didUpdateWidget(old);
    final moved = _recenterIfFollowing();
    final previousAccount = old.accounts.any((a) => a['id'] == account)
        ? account
        : null;
    if (moved ||
        old.revision != widget.revision ||
        old.db != widget.db ||
        previousAccount != activeAccount) {
      records = load();
    }
    _scheduleRollover();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshCalendar();
    } else {
      _rollover?.cancel();
    }
  }

  /// When following today, move to today's period if the calendar day has
  /// changed; a browsed historical period is left untouched.
  bool _recenterIfFollowing() {
    if (!followCurrent) return false;
    final current = ReportPeriod.containing(group, _clock());
    if (period.sameStart(current)) return false;
    period = current;
    return true;
  }

  void _refreshCalendar() {
    setState(() {
      if (_recenterIfFollowing()) records = load();
    });
    _scheduleRollover();
  }

  void _scheduleRollover() {
    _rollover?.cancel();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return;
    final now = _clock();
    final nextDay = DateTime(now.year, now.month, now.day + 1);
    // Historical periods stay selected; the rebuild updates arrow availability.
    _rollover = Timer(nextDay.difference(now), _refreshCalendar);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Fresh Reports always opens on the current month.
    period = ReportPeriod.containing('month', _clock());
    records = load();
    _scheduleRollover();
  }

  @override
  void dispose() {
    _rollover?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _shift(int delta) {
    final current = ReportPeriod.containing(group, _clock());
    final candidate = period.offset(delta);
    // Arrows alone browse periods, and never past the current period.
    if (candidate.start.isAfter(current.start)) return;
    setState(() {
      period = candidate;
      followCurrent = candidate.sameStart(current);
    });
    reload();
  }

  void _setGroup(String value) {
    // A chip tap — including a repeat tap, or a change from a browsed
    // historical period — always selects the period containing today,
    // using one local clock reading for the whole action.
    setState(() {
      period = ReportPeriod.containing(value, _clock());
      followCurrent = true;
    });
    reload();
  }

  Future<void> _filters() async {
    final result = await Navigator.push<ReportFilterResult>(
      context,
      MaterialPageRoute(
        builder: (_) => ReportFiltersPage(
          group: group,
          account: account,
          accounts: widget.accounts,
          lines: lines,
        ),
      ),
    );
    if (result == null || !mounted) return;
    final now = _clock();
    setState(() {
      account = result.account;
      lines = result.lines;
      // The filters page picks a group, not a date: like a chip tap it
      // selects the period containing today. An explicit range, if one is
      // ever supplied, selects the period containing its start.
      period = ReportPeriod.containing(
        result.group,
        result.range?.start ?? now,
      );
      followCurrent = period.sameStart(
        ReportPeriod.containing(result.group, now),
      );
    });
    reload();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final body = FutureBuilder<ReportData>(
      future: records,
      builder: (context, snap) {
        final waiting = snap.connectionState != ConnectionState.done;
        final failed = !waiting && (snap.hasError || !snap.hasData);
        if (waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (failed) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(ReportsText.of(context).error),
                TextButton(onPressed: reload, child: Text(s.retry)),
              ],
            ),
          );
        }
        final data = snap.data!;
        return _dashboard(context, data);
      },
    );
    // The period chrome stays mounted while a reload is in flight, so rapid
    // chip taps always land on the latest selection (which wins) instead of
    // disappearing behind a spinner. Totals are only rendered from the
    // completed snapshot, never under a new period's label.
    // Keep the pinned controls compact on short displays without shrinking
    // the 48 dp previous/next touch targets.
    final gap = MediaQuery.sizeOf(context).height < 680 ? 4.0 : 12.0;
    final chrome = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.embedded)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: s.reports,
              onBack: widget.onBack ?? () {},
              actionGlyph: 'gca7ef9f2d',
              actionLabel: s.filters,
              onAction: _filters,
            ),
          ),
        SizedBox(height: gap),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 21),
          child: _Segmented(
            values: const ['day', 'week', 'month'],
            labels: [s.daily, s.weekly, s.monthly],
            selected: group,
            onChanged: _setGroup,
          ),
        ),
        SizedBox(height: gap),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 21),
          child: _PeriodRow(
            label: _periodLabel(context, range),
            onPrevious: () => _shift(-1),
            onNext: _atCurrentPeriod ? null : () => _shift(1),
          ),
        ),
        SizedBox(height: gap),
      ],
    );
    if (widget.embedded) {
      return Column(
        children: [
          chrome,
          Expanded(child: body),
        ],
      );
    }
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: s.reports,
              onBack: widget.onBack ?? () => Navigator.maybePop(context),
              actionGlyph: 'gca7ef9f2d',
              actionLabel: s.filters,
              onAction: _filters,
            ),
          ),
          chrome,
          Expanded(child: body),
        ],
      ),
    );
  }

  Widget _dashboard(BuildContext context, ReportData data) {
    final s = AppLocalizations.of(context);
    final t = ReportsText.of(context);
    final current = data.current;
    final net = current.income - current.expense;
    final rate = hidden
        ? '••••'
        : current.income == 0
        ? '—'
        : '${(net * 100 / current.income).toStringAsFixed(1)}%';
    final top = current.categories
        .where((r) => (r['expense'] as int) > 0)
        .fold<Map<String, dynamic>?>(
          null,
          (best, r) =>
              best == null || (r['expense'] as int) > (best['expense'] as int)
              ? r
              : best,
        );
    return ListView(
      key: const PageStorageKey('reports'),
      padding: const EdgeInsets.fromLTRB(21, 0, 21, 24),
      children: [
        GlassPanel(
          light: true,
          radius: 23,
          padding: const EdgeInsets.fromLTRB(18, 15, 18, 13),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _moneyMetric(
                      context,
                      s.income,
                      widget.money(current.income),
                      GlassScope.of(context).positive,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 45,
                    color: GlassScope.of(context).hairline,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _moneyMetric(
                      context,
                      s.expenses,
                      widget.money(current.expense),
                      GlassScope.of(context).negative,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _ReportChart(
                rows: data.trend,
                lines: lines,
                money: widget.money,
                onTap: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CashFlowPage(
                      range: range,
                      group: group,
                      rows: data.trend,
                      money: widget.money,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        AccountSectionTitle(
          t.quickInsights,
          action: s.viewAll,
          onAction: () => Navigator.push<void>(
            context,
            MaterialPageRoute(
              builder: (_) => InsightsPage(
                range: range,
                group: group,
                current: current,
                money: widget.money,
                category: widget.category,
                hidden: hidden,
                db: widget.db,
                account: activeAccount,
              ),
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: _insight(
                context,
                'Net cash flow',
                widget.money(net),
                glyph: 'gf4078de79',
                tint: const Color(0xFF8DBEFF),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _insight(
                context,
                t.savingsRate,
                rate,
                glyph: 'g2be51ad64',
                tint: const Color(0xFFBCA0FF),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _insight(
                context,
                'Top category',
                top == null
                    ? t.unavailable
                    : widget.category(top['bucket'] as String),
                glyph: 'gba6195aaa',
                tint: const Color(0xFFF7C47C),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _insight(
                context,
                s.expenses,
                s.matchingTransactions(current.expenseCount),
                glyph: 'g07d48f577',
                tint: const Color(0xFF80CEC4),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (current.categories.isEmpty) Text(t.noBreakdown),
        GlassAction(
          text: 'Category breakdown',
          leading: const GlassGlyph('g2be51ad64', size: 19),
          onPressed: () => Navigator.push<void>(
            context,
            MaterialPageRoute(
              builder: (_) => BreakdownPage(
                range: range,
                group: group,
                current: current,
                money: widget.money,
                category: widget.category,
                hidden: hidden,
                db: widget.db,
                account: activeAccount,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _moneyMetric(
    BuildContext context,
    String label,
    String value,
    Color? color,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: accountMuted(context, 12.5)),
      const SizedBox(height: 5),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          value,
          maxLines: 1,
          style: accountText(
            21,
            weight: FontWeight.w600,
            color: color,
            spacing: -.5,
          ),
        ),
      ),
    ],
  );

  Widget _insight(
    BuildContext context,
    String label,
    String value, {
    required String glyph,
    required Color tint,
  }) => GlassPanel(
    light: true,
    radius: 21,
    padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: .11),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: GlassGlyph(
                  glyph,
                  size: 15,
                  color: GlassScope.of(context).readableTint(tint),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: accountMuted(context, 11.5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        if (value.contains('₹') || value.endsWith('%'))
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: accountText(16, weight: FontWeight.w600, spacing: -.35),
            ),
          )
        else
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: accountText(16, weight: FontWeight.w600, spacing: -.35),
          ),
      ],
    ),
  );

  String _periodLabel(BuildContext context, DateTimeRange value) {
    final m = MaterialLocalizations.of(context);
    return group == 'day'
        ? m.formatMediumDate(value.start)
        : group == 'week'
        ? '${m.formatShortDate(value.start)} – ${m.formatShortDate(value.end)}'
        : m.formatMonthYear(value.start);
  }
}

class _Segmented extends StatelessWidget {
  const _Segmented({
    required this.values,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });
  final List<String> values, labels;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final scope = GlassScope.of(context);
    return GlassPanel(
      light: true,
      radius: 30,
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(values[i]),
                child: Container(
                  height: 42,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    color: selected == values[i]
                        ? accountSkin(context).accent
                        : Colors.transparent,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: accountText(
                      13,
                      color: selected == values[i]
                          ? Colors.white
                          // White at 80% is correct on dark glass but
                          // invisible on the light tinted panel.
                          : scope.light
                          ? scope.mutedInk
                          : Colors.white.withValues(alpha: .8),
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

class _PeriodRow extends StatelessWidget {
  const _PeriodRow({
    required this.label,
    required this.onPrevious,
    required this.onNext,
  });
  final String label;
  final VoidCallback onPrevious;

  /// Null in the current period: Next is disabled there (the handler in
  /// [_ReportsState._shift] also guards against moving into the future).
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: Row(
      children: [
        AccountTopBar.circle(
          glyph: 'g7bd42deba',
          label: MaterialLocalizations.of(context).previousMonthTooltip,
          size: 32,
          onTap: onPrevious,
        ),
        Expanded(
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: accountText(15, weight: FontWeight.w600, spacing: -.3),
          ),
        ),
        Transform.rotate(
          angle: math.pi,
          child: Opacity(
            opacity: onNext == null ? .35 : 1,
            child: AccountTopBar.circle(
              glyph: 'g7bd42deba',
              label: MaterialLocalizations.of(context).nextMonthTooltip,
              size: 32,
              onTap: onNext,
            ),
          ),
        ),
      ],
    ),
  );
}

class _ReportChart extends StatelessWidget {
  const _ReportChart({
    required this.rows,
    required this.lines,
    required this.money,
    this.onTap,
  });
  final List<Map<String, dynamic>> rows;
  final bool lines;
  final String Function(int) money;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final maxValue = rows.fold<int>(
      0,
      (n, r) => math.max(n, math.max(r['income'] as int, r['expense'] as int)),
    );
    final chart = maxValue == 0
        ? SizedBox(
            height: 130,
            child: Center(
              child: Text(s.noResults, style: accountMuted(context)),
            ),
          )
        : SizedBox(
            height: 150,
            child: lines
                ? CustomPaint(
                    painter: _LineChartPainter(
                      rows: rows,
                      income: GlassScope.of(context).positive,
                      expense: GlassScope.of(context).negative,
                    ),
                    child: const SizedBox.expand(),
                  )
                : _BarChart(rows: rows, maxValue: maxValue),
          );
    return Semantics(
      container: true,
      label: rows
          .map(
            (r) =>
                "${r['bucket']}: ${s.income} ${money(r['income'] as int)}, ${s.expense} ${money(r['expense'] as int)}",
          )
          .join('; '),
      child: Column(
        children: [
          GestureDetector(
            key: ValueKey(lines ? 'report-line' : 'report-bar'),
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: SizedBox(width: double.infinity, child: chart),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 18,
            runSpacing: 6,
            children: [
              _legend(context, s.expenses, GlassScope.of(context).negative),
              _legend(context, s.income, GlassScope.of(context).positive),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legend(BuildContext context, String label, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
      const SizedBox(width: 6),
      Text(label, style: accountMuted(context, 11.5)),
    ],
  );
}

class _BarChart extends StatelessWidget {
  const _BarChart({required this.rows, required this.maxValue});
  final List<Map<String, dynamic>> rows;
  final int maxValue;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: LayoutBuilder(
      builder: (context, box) {
        // Keep both bars and a readable date label for every bucket. The
        // bucket is at least 44dp, wider when a localized label (for
        // example a Hindi month name) or enlarged text needs more room;
        // the strip then scrolls horizontally instead of squeezing labels.
        var bucketWidth = 44.0;
        final labelStyle = accountMuted(context, 10.5);
        for (final row in rows) {
          final painter = TextPainter(
            text: TextSpan(
              text: _shortBucket(context, row['bucket'] as String),
              style: labelStyle,
            ),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout();
          bucketWidth = math.max(bucketWidth, painter.width + 10);
          painter.dispose();
        }
        final width = rows.length * bucketWidth;
        final bars = Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final row in rows)
              Expanded(
                child: Column(
                  children: [
                    SizedBox(
                      height: 110,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _bar(
                            (row['expense'] as int) / maxValue,
                            GlassScope.of(context).negative,
                          ),
                          const SizedBox(width: 3),
                          _bar(
                            (row['income'] as int) / maxValue,
                            GlassScope.of(context).positive,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _shortBucket(context, row['bucket'] as String),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: accountMuted(context, 10.5),
                    ),
                  ],
                ),
              ),
          ],
        );
        if (width <= box.maxWidth) return bars;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          // Start at the selected (rightmost) bucket when large text needs scrolling.
          reverse: true,
          child: SizedBox(width: width, child: bars),
        );
      },
    ),
  );

  Widget _bar(double fraction, Color color) => Container(
    width: 11,
    height: fraction == 0 ? 0 : math.max(3, 102 * fraction.clamp(0.0, 1.0)),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [color, color.withValues(alpha: .68)],
      ),
      borderRadius: BorderRadius.circular(8),
    ),
  );

  String _shortBucket(BuildContext context, String bucket) {
    final date = DateTime.tryParse(bucket.length == 7 ? '$bucket-01' : bucket);
    if (date == null) return bucket;
    if (bucket.length == 7) {
      return DateFormat.MMM(Localizations.localeOf(context).toLanguageTag())
          .format(date);
    }
    return '${date.day}';
  }
}

class _LineChartPainter extends CustomPainter {
  const _LineChartPainter({
    required this.rows,
    required this.income,
    required this.expense,
  });
  final List<Map<String, dynamic>> rows;
  final Color income, expense;

  @override
  void paint(Canvas canvas, Size size) {
    if (rows.isEmpty) return;
    final maxValue = rows.fold<int>(
      1,
      (n, r) => math.max(n, math.max(r['income'] as int, r['expense'] as int)),
    );
    final dx = size.width / math.max(1, rows.length - 1);
    Path path(String key, Color color) {
      final p = Path();
      for (var i = 0; i < rows.length; i++) {
        final point = Offset(
          dx * i,
          size.height -
              8 -
              (size.height - 16) * (rows[i][key] as int) / maxValue,
        );
        if (i == 0) {
          p.moveTo(point.dx, point.dy);
        } else {
          p.lineTo(point.dx, point.dy);
        }
      }
      return p;
    }

    for (final entry in [('income', income), ('expense', expense)]) {
      canvas.drawPath(
        path(entry.$1, entry.$2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = entry.$2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter old) =>
      old.rows != rows || old.income != income || old.expense != expense;
}

// ---------------------------------------------------------------------------
// 084 Cash flow
// ---------------------------------------------------------------------------

class CashFlowPage extends StatefulWidget {
  const CashFlowPage({
    super.key,
    required this.range,
    required this.group,
    required this.rows,
    required this.money,
  });
  final DateTimeRange range;
  final String group;
  final List<Map<String, dynamic>> rows;
  final String Function(int) money;

  @override
  State<CashFlowPage> createState() => _CashFlowPageState();
}

class _CashFlowPageState extends State<CashFlowPage> {
  DateTimeRange get range => widget.range;
  String get group => widget.group;
  List<Map<String, dynamic>> get rows => widget.rows;
  String Function(int) get money => widget.money;
  bool lines = false;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final m = MaterialLocalizations.of(context);
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: 'Cash flow',
              onBack: () => Navigator.maybePop(context),
              actionGlyph: 'g2be51ad64',
              actionLabel: lines ? 'Bar chart' : 'Line chart',
              onAction: () => setState(() => lines = !lines),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: Text(
              group == 'month'
                  ? m.formatMonthYear(range.start)
                  : '${m.formatShortDate(range.start)} – ${m.formatShortDate(range.end)}',
              textAlign: TextAlign.center,
              style: accountText(15, weight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 12, 21, 24),
              children: [
                GlassPanel(
                  light: true,
                  radius: 23,
                  padding: const EdgeInsets.fromLTRB(18, 15, 18, 13),
                  child: _ReportChart(rows: rows, lines: lines, money: money),
                ),
                const SizedBox(height: 20),
                AccountSectionTitle(switch (group) {
                  'day' => 'Daily totals',
                  'week' => 'Weekly totals',
                  _ => 'Monthly totals',
                }, action: '${s.income} / ${s.expense}'),
                // Bound the number of rows built by each lazy list child.
                for (var end = rows.length; end > 0; end -= 5)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AccountGroup(
                      children: [
                        for (final row
                            in rows
                                .sublist(end < 5 ? 0 : end - 5, end)
                                .reversed)
                          AccountCell(
                            leadingWidget: const Icon(
                              Icons.calendar_today_outlined,
                              size: 18,
                            ),
                            key: ValueKey("report-row-$group-${row['bucket']}"),
                            title: _bucketTitle(
                              context,
                              row['bucket'] as String,
                            ),
                            trailing: Wrap(
                              spacing: 12,
                              runSpacing: 4,
                              alignment: WrapAlignment.end,
                              children: [
                                Text(
                                  money(row['income'] as int),
                                  style: accountText(
                                    13,
                                    weight: FontWeight.w600,
                                    color: GlassScope.of(context).positive,
                                  ),
                                ),

                                Text(
                                  money(row['expense'] as int),
                                  style: accountText(
                                    13,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _bucketTitle(BuildContext context, String bucket) {
    final date = DateTime.tryParse(bucket.length == 7 ? '$bucket-01' : bucket);
    if (date == null) return bucket;
    final m = MaterialLocalizations.of(context);
    return switch (group) {
      'day' => m.formatMediumDate(date),
      'week' =>
        '${m.formatShortDate(date)} – ${m.formatShortDate(date.add(const Duration(days: 6)))}',
      _ => m.formatMonthYear(date),
    };
  }
}

// ---------------------------------------------------------------------------
// 085 Quick insights
// ---------------------------------------------------------------------------

class InsightsPage extends StatelessWidget {
  const InsightsPage({
    super.key,
    required this.range,
    required this.group,
    required this.current,
    required this.money,
    required this.category,
    required this.hidden,
    required this.db,
    this.account,
  });
  final DateTimeRange range;
  final String group;
  final ReportSnapshot current;
  final String Function(int) money;
  final String Function(String) category;
  final bool hidden;
  final Ledger db;
  final int? account;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final m = MaterialLocalizations.of(context);
    final now = DateTime.now();
    final days = reportElapsedDays(range.start, range.end, now);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    var elapsedExpense = 0;
    Map<String, dynamic>? peak;
    for (final row in current.days) {
      final day = DateTime.parse(row['bucket'] as String);
      if (day.isBefore(tomorrow)) {
        elapsedExpense += row['expense'] as int;
        if ((row['expense'] as int) > 0 &&
            (peak == null ||
                (row['expense'] as int) > (peak['expense'] as int))) {
          peak = row;
        }
      }
    }
    final top = current.categories
        .where((r) => (r['expense'] as int) > 0)
        .fold<Map<String, dynamic>?>(
          null,
          (best, r) =>
              best == null || (r['expense'] as int) > (best['expense'] as int)
              ? r
              : best,
        );
    final net = current.income - current.expense;
    final rate = current.income == 0
        ? 0.0
        : (net / current.income).clamp(0.0, 1.0);
    final rateText = hidden
        ? '••••'
        : current.income == 0
        ? '—'
        : '${(rate * 100).toStringAsFixed(1)}%';
    final avg = current.expenseCount == 0
        ? '—'
        : money(reportRoundedAverage(current.expense, current.expenseCount));
    final daily = days == 0
        ? '—'
        : money(reportRoundedAverage(elapsedExpense, days));
    final largest = current.largest;
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: 'Quick insights',
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: Text(
              group == 'month'
                  ? m.formatMonthYear(range.start)
                  : '${m.formatShortDate(range.start)} – ${m.formatShortDate(range.end)}',
              textAlign: TextAlign.center,
              style: accountText(15, weight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 12, 21, 24),
              children: [
                GlassPanel(
                  light: true,
                  radius: 23,
                  padding: const EdgeInsets.fromLTRB(18, 17, 18, 17),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Net cash flow',
                              style: accountMuted(context, 13),
                            ),
                            const SizedBox(height: 5),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                money(net),
                                maxLines: 1,
                                style: accountText(
                                  34,
                                  weight: FontWeight.w600,
                                  spacing: -1.5,
                                ),
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              account == null ? s.allAccounts : '',
                              style: accountMuted(context, 12.5),
                            ),
                          ],
                        ),
                      ),
                      _PercentRing(
                        percent: rate,
                        value: rateText,
                        caption: 'saved',
                        size: 104,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                AccountSectionTitle('Highlights'),
                AccountGroup(
                  children: [
                    _highlight(
                      context,
                      'Daily expense average',
                      '$days days',
                      daily,
                      'g2be51ad64',
                      const Color(0xFF8DBEFF),
                    ),
                    _highlight(
                      context,
                      'Average expense',
                      '${current.expenseCount} transactions',
                      avg,
                      'g07d48f577',
                      const Color(0xFFF7C47C),
                    ),
                    _highlight(
                      context,
                      'Top category',
                      top == null ? '—' : category(top['bucket'] as String),
                      top == null ? '—' : money(top['expense'] as int),
                      'gba6195aaa',
                      const Color(0xFF80CEC4),
                    ),
                    _highlight(
                      context,
                      'Peak day',
                      peak == null
                          ? '—'
                          : m.formatMediumDate(
                              DateTime.parse(peak['bucket'] as String),
                            ),
                      peak == null ? '—' : money(peak['expense'] as int),
                      'g6268583ae',
                      const Color(0xFFBCA0FF),
                    ),
                    _highlight(
                      context,
                      'Largest expense',
                      largest == null
                          ? '—'
                          : category(largest['category'] as String),
                      largest == null ? '—' : money(largest['amount'] as int),
                      'g05f3c3574',
                      const Color(0xFFFF8797),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 6, 21, 12),
            child: GlassAction(
              text: 'See breakdown',
              leading: const GlassGlyph('g2be51ad64', size: 20),
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => BreakdownPage(
                    range: range,
                    group: group,
                    current: current,
                    money: money,
                    category: category,
                    hidden: hidden,
                    db: db,
                    account: account,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _highlight(
    BuildContext context,
    String title,
    String subtitle,
    String value,
    String glyph,
    Color tint,
  ) => AccountCell(
    title: title,
    subtitle: subtitle,
    glyph: glyph,
    tint: tint,
    value: value,
    onTap: null,
  );
}

class _PercentRing extends StatelessWidget {
  const _PercentRing({
    required this.percent,
    required this.value,
    required this.caption,
    this.size = 110,
  });
  final double percent;
  final String value, caption;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _PercentRingPainter(
        percent: percent,
        accent: accountSkin(context).accent,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: accountText(
              size * .22,
              weight: FontWeight.w600,
              spacing: -.6,
            ),
          ),
          Text(caption, style: accountMuted(context, size * .115)),
        ],
      ),
    ),
  );
}

class _PercentRingPainter extends CustomPainter {
  const _PercentRingPainter({required this.percent, required this.accent});
  final double percent;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * .085;
    final center = size.center(Offset.zero);
    final radius = (size.width - stroke) / 2;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = Colors.white.withValues(alpha: .09),
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * percent.clamp(0.0, 1.0),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = accent,
    );
  }

  @override
  bool shouldRepaint(covariant _PercentRingPainter old) =>
      old.percent != percent || old.accent != accent;
}

// ---------------------------------------------------------------------------
// 086 Category breakdown
// ---------------------------------------------------------------------------

class BreakdownPage extends StatefulWidget {
  const BreakdownPage({
    super.key,
    required this.range,
    required this.group,
    required this.current,
    required this.money,
    required this.category,
    required this.hidden,
    required this.db,
    this.account,
  });
  final DateTimeRange range;
  final String group;
  final ReportSnapshot current;
  final String Function(int) money;
  final String Function(String) category;
  final bool hidden;
  final Ledger db;
  final int? account;

  @override
  State<BreakdownPage> createState() => _BreakdownPageState();
}

class _BreakdownPageState extends State<BreakdownPage> {
  String kind = 'expense';

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final m = MaterialLocalizations.of(context);
    final rows =
        widget.current.categories.where((r) => (r[kind] as int) > 0).toList()
          ..sort((a, b) => (b[kind] as int).compareTo(a[kind] as int));
    final total = rows.fold<int>(0, (sum, r) => sum + (r[kind] as int));
    final palette = [
      const Color(0xFFF7C47C),
      const Color(0xFF8DBEFF),
      const Color(0xFFBCA0FF),
      const Color(0xFFFF8797),
      const Color(0xFF80CEC4),
      const Color(0xFFA2DB8D),
    ];
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: 'Category breakdown',
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: Text(
              widget.group == 'month'
                  ? m.formatMonthYear(widget.range.start)
                  : '${m.formatShortDate(widget.range.start)} – ${m.formatShortDate(widget.range.end)}',
              textAlign: TextAlign.center,
              style: accountText(15, weight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 12, 21, 24),
              children: [
                _Segmented(
                  values: const ['expense', 'income'],
                  labels: [s.expenses, s.income],
                  selected: kind,
                  onChanged: (value) => setState(() => kind = value),
                ),
                const SizedBox(height: 16),
                Center(
                  child: SizedBox.square(
                    dimension: 170,
                    child: CustomPaint(
                      key: const ValueKey('report-breakdown'),
                      painter: _DonutPainter(
                        values: [for (final row in rows) row[kind] as int],
                        colors: [
                          for (var i = 0; i < rows.length; i++)
                            palette[i % palette.length],
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              widget.money(total),
                              style: accountText(
                                24,
                                weight: FontWeight.w600,
                                spacing: -.7,
                              ),
                            ),
                          ),
                          Text(
                            '${rows.length} ${kind == 'expense' ? s.expenses : s.income}',
                            style: accountMuted(context, 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                AccountSectionTitle(
                  'By category',
                  action: kind == 'expense'
                      ? 'Share of expenses'
                      : 'Share of income',
                ),
                if (rows.isEmpty)
                  GlassPanel(
                    light: true,
                    radius: 23,
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      ReportsText.of(context).noBreakdown,
                      textAlign: TextAlign.center,
                      style: accountMuted(context, 13),
                    ),
                  )
                else
                  AccountGroup(
                    children: [
                      for (var i = 0; i < rows.length; i++)
                        AccountCell(
                          title: widget.category(rows[i]['bucket'] as String),
                          subtitle: total == 0
                              ? '0%'
                              : '${((rows[i][kind] as int) * 100 / total).toStringAsFixed(1)}%',
                          leadingWidget: CategoryGlyph(
                            rows[i]['bucket'] as String,
                            size: 37,
                            tintOverride: palette[i % palette.length],
                          ),
                          value: widget.money(rows[i][kind] as int),
                          onTap: null,
                        ),
                    ],
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 6, 21, 12),
            child: GlassAction(
              text: 'View transactions',
              leading: const GlassGlyph('g2e8105f73', size: 19),
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => _CategoryTransactionsPage(
                    db: widget.db,
                    range: widget.range,
                    categoryName: kind == 'expense' ? s.expenses : s.income,
                    kind: kind,
                    money: widget.money,
                    account: widget.account,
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

class _DonutPainter extends CustomPainter {
  const _DonutPainter({required this.values, required this.colors});
  final List<int> values;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<int>(0, (a, b) => a + b);
    final stroke = size.width * .09;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: (size.width - stroke) / 2,
    );
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = Colors.white.withValues(alpha: .08);
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    if (total == 0) return;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = math.pi * 2 * values[i] / total;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = colors[i % colors.length],
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.values != values || old.colors != colors;
}

class _CategoryTransactionsPage extends StatefulWidget {
  const _CategoryTransactionsPage({
    required this.db,
    required this.range,
    required this.categoryName,
    required this.kind,
    required this.money,
    this.account,
  });
  final Ledger db;
  final DateTimeRange range;
  final String categoryName;
  final String kind;
  final String Function(int) money;
  final int? account;

  @override
  State<_CategoryTransactionsPage> createState() =>
      _CategoryTransactionsPageState();
}

class _CategoryTransactionsPageState extends State<_CategoryTransactionsPage> {
  late Future<List<Map<String, dynamic>>> rows;

  @override
  void initState() {
    super.initState();
    rows = widget.db.history(
      kind: widget.kind,
      account: widget.account,
      start: widget.range.start,
      end: DateTime(
        widget.range.end.year,
        widget.range.end.month,
        widget.range.end.day + 1,
      ),
      limit: 300,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: widget.categoryName,
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: FutureBuilder(
              future: rows,
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final data = snap.data!;
                if (data.isEmpty) {
                  return Center(
                    child: Text(
                      s.noTransactionsInPeriod,
                      style: accountMuted(context, 13),
                    ),
                  );
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(21, 8, 21, 24),
                  children: [
                    AccountGroup(
                      children: [
                        for (final e in data)
                          AccountCell(
                            title: e['title'] as String? ?? widget.categoryName,
                            subtitle:
                                '${e['account'] ?? ''} · ${MaterialLocalizations.of(context).formatMediumDate(DateTime.fromMillisecondsSinceEpoch(e['stamp'] as int))}',
                            leadingWidget: CategoryGlyph(
                              e['title'] as String? ?? widget.categoryName,
                              size: 37,
                            ),
                            value: widget.kind == 'expense'
                                ? '−${widget.money(e['amount'] as int? ?? 0)}'
                                : '+${widget.money(e['amount'] as int? ?? 0)}',
                            onTap: null,
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 087 Report filters
// ---------------------------------------------------------------------------

class ReportFilterResult {
  const ReportFilterResult({
    required this.group,
    required this.account,
    required this.lines,
    this.range,
  });
  final String group;
  final int? account;
  final bool lines;
  final DateTimeRange? range;
}

class ReportFiltersPage extends StatefulWidget {
  const ReportFiltersPage({
    super.key,
    required this.group,
    required this.account,
    required this.accounts,
    required this.lines,
  });
  final String group;
  final int? account;
  final List<Map<String, dynamic>> accounts;
  final bool lines;

  @override
  State<ReportFiltersPage> createState() => _ReportFiltersPageState();
}

class _ReportFiltersPageState extends State<ReportFiltersPage> {
  late String group;
  int? account;
  late bool lines;

  @override
  void initState() {
    super.initState();
    group = widget.group;
    account = widget.account;
    lines = widget.lines;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: 'Report filters',
              onBack: () => Navigator.maybePop(context),
              actionGlyph: 'g2c5c279f0',
              actionLabel: s.resetFilters,
              onAction: () => setState(() {
                group = 'month';
                account = null;
                lines = false;
              }),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 10, 21, 24),
              children: [
                AccountSectionTitle('Period'),
                _Segmented(
                  values: const ['day', 'week', 'month'],
                  labels: [s.daily, s.weekly, s.monthly],
                  selected: group,
                  onChanged: (value) => setState(() => group = value),
                ),
                const SizedBox(height: 20),
                AccountSectionTitle('Accounts'),
                AccountGroup(
                  children: [
                    AccountCell(
                      title: 'All accounts',
                      glyph: 'gaebcabc89',
                      tint: accountLink(context),
                      trailing: account == null
                          ? GlassGlyph(
                              'g832266c79',
                              size: 18,
                              color: accountLink(context),
                            )
                          : _emptyCheck(context),
                      onTap: () => setState(() => account = null),
                    ),
                    for (final a in widget.accounts)
                      AccountCell(
                        title: a['name'] as String,
                        glyph: accountGlyph(a['kind'] as String),
                        tint: accountTint(a['kind'] as String),
                        trailing: account == a['id']
                            ? GlassGlyph(
                                'g832266c79',
                                size: 18,
                                color: accountLink(context),
                              )
                            : _emptyCheck(context),
                        onTap: () => setState(() => account = a['id'] as int),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                AccountSectionTitle('Chart type'),
                _Segmented(
                  values: const ['bar', 'line'],
                  labels: [
                    ReportsText.of(context).barChart,
                    ReportsText.of(context).lineChart,
                  ],
                  selected: lines ? 'line' : 'bar',
                  onChanged: (value) => setState(() => lines = value == 'line'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 6, 21, 12),
            child: GlassAction(
              text: s.applyFilters,
              leading: const GlassGlyph('g34fcf2b4f', size: 20),
              onPressed: () => Navigator.pop(
                context,
                ReportFilterResult(
                  group: group,
                  account: account,
                  lines: lines,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyCheck(BuildContext context) => Container(
    width: 20,
    height: 20,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white.withValues(alpha: .45)),
    ),
  );
}
