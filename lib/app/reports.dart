import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../core/database.dart';
import '../l10n/app_localizations.dart';
import '../l10n/reports_text.dart';
import 'design.dart';
import 'report_data.dart';

class Reports extends StatefulWidget {
  final Ledger db;
  final List<Map<String, dynamic>> accounts;
  final String Function(int) money;
  final String Function(String) category;
  final int revision;
  const Reports({
    super.key,
    required this.db,
    required this.accounts,
    required this.money,
    required this.category,
    this.revision = 0,
  });
  @override
  State<Reports> createState() => _ReportsState();
}

class _ReportsState extends State<Reports> {
  late DateTimeRange range;
  String group = 'month';
  String kind = 'expense';
  String breakdown = 'category';
  int? account;
  bool lines = false;
  late Future<ReportSnapshot> records;
  bool get hidden => widget.money(0) == '••••';

  Future<ReportSnapshot> load() => loadReportSnapshot(
    widget.db,
    group,
    range.start,
    DateTime(range.end.year, range.end.month, range.end.day + 1),
    account: account,
  );
  void reload() => setState(() {
    records = load();
  });
  @override
  void didUpdateWidget(covariant Reports old) {
    super.didUpdateWidget(old);
    if (old.revision != widget.revision) records = load();
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    range = DateTimeRange(
      start: DateTime(now.year, now.month),
      end: DateTime(now.year, now.month + 1, 0),
    );
    records = load();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final t = ReportsText.of(context);
    final m = MaterialLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.reports)),
      body: FutureBuilder<ReportSnapshot>(
        future: records,
        builder: (context, snap) {
          final waiting = snap.connectionState != ConnectionState.done;
          final failed = !waiting && (snap.hasError || !snap.hasData);
          final data = waiting || failed ? null : snap.data;
          return ListView.builder(
            key: const PageStorageKey('reports'),
            padding: Brand.inset,
            itemCount: 1 + (data?.rows.length ?? 0),
            itemBuilder: (context, index) {
              if (index > 0) {
                final row = data!.rows[index - 1];
                return ListTile(
                  key: ValueKey('report-row-$group-${row['bucket']}'),
                  title: Text(
                    group == 'category'
                        ? _categoryName(row['bucket'] as String, t)
                        : '${row['bucket']}',
                  ),
                  subtitle: Text(
                    '${s.income}  ${widget.money(row['income'] as int)} · ${s.expense}  ${widget.money(row['expense'] as int)}',
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextButton.icon(
                    icon: const Icon(Icons.date_range),
                    label: Text(
                      '${m.formatShortDate(range.start)} – ${m.formatShortDate(range.end)}',
                    ),
                    onPressed: () async {
                      final picked = await showDateRangePicker(
                        context: context,
                        initialDateRange: range,
                        firstDate: DateTime(1900),
                        lastDate: DateTime(2200),
                      );
                      if (picked != null && mounted) {
                        range = picked;
                        reload();
                      }
                    },
                  ),
                  DropdownButtonFormField<int>(
                    initialValue: account ?? 0,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: s.account),
                    items: [
                      DropdownMenuItem(value: 0, child: Text(s.all)),
                      for (final a in widget.accounts)
                        DropdownMenuItem(
                          value: a['id'] as int,
                          child: Text(
                            a['name'] as String,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      account = v == 0 ? null : v;
                      reload();
                    },
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final p in {
                        'day': s.daily,
                        'week': s.weekly,
                        'month': s.monthly,
                        'category': s.category,
                        'account': s.account,
                      }.entries)
                        ChoiceChip(
                          label: Text(p.value),
                          selected: group == p.key,
                          onSelected: (_) {
                            group = p.key;
                            reload();
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (waiting)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (failed)
                    Column(
                      children: [
                        Text(t.error),
                        TextButton(onPressed: reload, child: Text(s.retry)),
                      ],
                    )
                  else if (data != null) ...[
                    _summary(context, data),
                    const SizedBox(height: 16),
                    _insights(context, data),
                    const SizedBox(height: 16),
                    _chart(context, data.rows),
                    const SizedBox(height: 16),
                    _breakdown(context, data),
                    const SizedBox(height: 16),
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _summary(BuildContext context, ReportSnapshot data) {
    final s = AppLocalizations.of(context), c = Brand.colors(context);
    return Panel(
      child: LayoutBuilder(
        builder: (context, box) {
          final items = [
            (s.income, data.income, c.income),
            (s.expense, data.expense, c.expense),
            (s.netCash, data.income - data.expense, c.transfer),
          ];
          final wide =
              box.maxWidth >= 310 &&
              MediaQuery.textScalerOf(context).scale(14) <= 18;
          Widget metric((String, int, Color) item) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.$1,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: item.$3),
              ),
              const SizedBox(height: 4),
              FittedBox(
                alignment: Alignment.centerLeft,
                fit: BoxFit.scaleDown,
                child: MoneyText(
                  widget.money(item.$2),
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: item.$3),
                ),
              ),
            ],
          );
          return wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final item in items)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: metric(item),
                        ),
                      ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < items.length; i++) ...[
                      if (i > 0) const SizedBox(height: 12),
                      metric(items[i]),
                    ],
                  ],
                );
        },
      ),
    );
  }

  Widget _insights(BuildContext context, ReportSnapshot data) {
    final s = AppLocalizations.of(context),
        t = ReportsText.of(context),
        c = Brand.colors(context),
        m = MaterialLocalizations.of(context);
    final now = DateTime.now();
    final days = reportElapsedDays(range.start, range.end, now);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    var elapsedExpense = 0;
    Map<String, dynamic>? peak;
    for (final row in data.days) {
      final value = row['expense'] as int;
      if (DateTime.parse(row['bucket'] as String).isBefore(tomorrow)) {
        elapsedExpense += value;
      }
      if (value > 0 && (peak == null || value > (peak['expense'] as int))) {
        peak = row;
      }
    }
    Map<String, dynamic>? top;
    for (final row in data.categories) {
      final value = row['expense'] as int;
      if (value > 0 && (top == null || value > (top['expense'] as int))) {
        top = row;
      }
    }
    final largest = data.largest;
    final rate = hidden
        ? '••••'
        : data.income == 0
        ? '—'
        : '${((data.income - data.expense) * 100 / data.income).toStringAsFixed(1)}%';
    final avg = data.expenseCount == 0
        ? '—'
        : widget.money(reportRoundedAverage(data.expense, data.expenseCount));
    final daily = days == 0
        ? '—'
        : widget.money(reportRoundedAverage(elapsedExpense, days));
    final peakDate = peak == null
        ? t.unavailable
        : m.formatMediumDate(DateTime.parse(peak['bucket'] as String));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Text(t.quickInsights, style: Brand.sectionTitle),
            Text(
              s.matchingTransactions(data.count),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: c.muted),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, box) {
            final two =
                box.maxWidth >= 300 &&
                MediaQuery.textScalerOf(context).scale(14) <= 19;
            final w = two ? (box.maxWidth - 8) / 2 : box.maxWidth;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                SizedBox(
                  width: w,
                  child: _insightTile(
                    context,
                    Icons.savings_outlined,
                    t.savingsRate,
                    rate,
                    widget.money(data.income - data.expense),
                    tooltip: t.savingsHelp,
                  ),
                ),
                SizedBox(
                  width: w,
                  child: _insightTile(
                    context,
                    Icons.calendar_today_outlined,
                    t.averageDaily,
                    daily,
                    '',
                    tooltip: t.dailyHelp,
                  ),
                ),
                SizedBox(
                  width: w,
                  child: _insightTile(
                    context,
                    Icons.receipt_long_outlined,
                    t.averageTransaction,
                    avg,
                    s.matchingTransactions(data.expenseCount),
                  ),
                ),
                SizedBox(
                  width: w,
                  child: _insightTile(
                    context,
                    Icons.trending_up_rounded,
                    t.peakDay,
                    peakDate,
                    peak == null ? '' : widget.money(peak['expense'] as int),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        _detailTile(
          context,
          t.topCategory,
          top == null
              ? t.unavailable
              : _categoryName(top['bucket'] as String, t),
          top == null ? '—' : widget.money(top['expense'] as int),
          top == null || hidden
              ? ''
              : '${((top['expense'] as int) * 100 / data.expense).toStringAsFixed(1)}%',
          Icons.pie_chart_outline,
        ),
        const SizedBox(height: 8),
        _detailTile(
          context,
          t.largestExpense,
          largest == null
              ? t.unavailable
              : _categoryName(largest['category'] as String, t),
          largest == null ? '—' : widget.money(largest['amount'] as int),
          largest == null
              ? ''
              : m.formatMediumDate(
                  DateTime.fromMillisecondsSinceEpoch(largest['stamp'] as int),
                ),
          Icons.receipt_long_outlined,
        ),
      ],
    );
  }

  String _categoryName(String name, ReportsText text) =>
      name.isEmpty ? text.uncategorized : widget.category(name);

  Widget _insightTile(
    BuildContext context,
    IconData icon,
    String label,
    String value,
    String secondary, {
    String? tooltip,
  }) {
    final c = Brand.colors(context);
    final child = Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                size: 20,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (secondary.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              secondary,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: c.muted),
            ),
          ],
        ],
      ),
    );
    return tooltip == null ? child : Tooltip(message: tooltip, child: child);
  }

  Widget _detailTile(
    BuildContext context,
    String label,
    String name,
    String value,
    String detail,
    IconData icon,
  ) {
    final c = Brand.colors(context);
    return Panel(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: c.muted),
                ),
                const SizedBox(height: 3),
                Text(name, style: Theme.of(context).textTheme.titleMedium),
                if (detail.isNotEmpty)
                  Text(
                    detail,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: c.muted),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _chart(BuildContext context, List<Map<String, dynamic>> rows) {
    final s = AppLocalizations.of(context),
        t = ReportsText.of(context),
        c = Brand.colors(context);
    final maxValue = rows.fold<int>(
      0,
      (n, r) => math.max(n, math.max(r['income'] as int, r['expense'] as int)),
    );
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(s.reports, style: Brand.sectionTitle),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: t.barChart,
                    isSelected: !lines,
                    onPressed: () => setState(() => lines = false),
                    icon: const Icon(Icons.bar_chart),
                  ),
                  IconButton(
                    tooltip: t.lineChart,
                    isSelected: lines,
                    onPressed: () => setState(() => lines = true),
                    icon: const Icon(Icons.show_chart),
                  ),
                ],
              ),
            ],
          ),
          if (maxValue == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text(s.noResults)),
            )
          else ...[
            const SizedBox(height: 12),
            Semantics(
              container: true,
              label: rows
                  .map(
                    (r) =>
                        "${r['bucket']}: ${s.income} ${widget.money(r['income'] as int)}, ${s.expense} ${widget.money(r['expense'] as int)}",
                  )
                  .join('; '),
              child: ExcludeSemantics(
                child: SizedBox(
                  height: 190,
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final width = math.max(box.maxWidth, rows.length * 28.0);
                      final titles = FlTitlesData(
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: !hidden,
                            reservedSize: 58,
                            interval: math.max(1.0, maxValue * 1.2 / 3),
                            getTitlesWidget: (value, meta) => Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  widget.money(value.round()),
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ),
                            ),
                          ),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 26,
                            getTitlesWidget: (v, meta) {
                              final i = v.toInt();
                              if (i < 0 ||
                                  i >= rows.length ||
                                  i % math.max(1, (rows.length / 6).ceil()) !=
                                      0) {
                                return const SizedBox.shrink();
                              }
                              final bucket = '${rows[i]['bucket']}';
                              final label = switch (group) {
                                'month' =>
                                  bucket.length >= 7
                                      ? bucket.substring(5)
                                      : bucket,
                                'day' =>
                                  bucket.length >= 10
                                      ? bucket.substring(8)
                                      : bucket,
                                'week' =>
                                  bucket.length >= 10
                                      ? bucket.substring(5)
                                      : bucket,
                                _ => '${i + 1}',
                              };
                              return Text(
                                label,
                                style: Theme.of(context).textTheme.labelSmall,
                              );
                            },
                          ),
                        ),
                      );
                      final chart = lines
                          ? LineChart(
                              LineChartData(
                                minY: 0,
                                maxY: maxValue * 1.2,
                                titlesData: titles,
                                borderData: FlBorderData(show: false),
                                gridData: FlGridData(
                                  show: true,
                                  drawVerticalLine: false,
                                  getDrawingHorizontalLine: (_) =>
                                      FlLine(color: c.border, strokeWidth: 1),
                                ),
                                lineTouchData: const LineTouchData(
                                  enabled: false,
                                ),
                                lineBarsData: [
                                  for (final e in [
                                    ('income', c.income),
                                    ('expense', c.expense),
                                  ])
                                    LineChartBarData(
                                      spots: [
                                        for (var i = 0; i < rows.length; i++)
                                          FlSpot(
                                            i.toDouble(),
                                            (rows[i][e.$1] as int).toDouble(),
                                          ),
                                      ],
                                      color: e.$2,
                                      barWidth: 2,
                                      dotData: FlDotData(
                                        show: rows.length == 1,
                                      ),
                                    ),
                                ],
                              ),
                            )
                          : BarChart(
                              BarChartData(
                                maxY: maxValue * 1.2,
                                alignment: BarChartAlignment.spaceAround,
                                barTouchData: BarTouchData(enabled: false),
                                borderData: FlBorderData(show: false),
                                gridData: FlGridData(
                                  show: true,
                                  drawVerticalLine: false,
                                  getDrawingHorizontalLine: (_) =>
                                      FlLine(color: c.border, strokeWidth: 1),
                                ),
                                titlesData: titles,
                                barGroups: [
                                  for (var i = 0; i < rows.length; i++)
                                    BarChartGroupData(
                                      x: i,
                                      barsSpace: 2,
                                      barRods: [
                                        BarChartRodData(
                                          toY: (rows[i]['income'] as int)
                                              .toDouble(),
                                          width: 6,
                                          color: c.income,
                                        ),
                                        BarChartRodData(
                                          toY: (rows[i]['expense'] as int)
                                              .toDouble(),
                                          width: 6,
                                          color: c.expense,
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            );
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(width: width, child: chart),
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              children: [
                for (final entry in [
                  (s.income, c.income),
                  (s.expense, c.expense),
                ])
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, size: 10, color: entry.$2),
                      const SizedBox(width: 6),
                      Text(entry.$1),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _breakdown(BuildContext context, ReportSnapshot data) {
    final s = AppLocalizations.of(context),
        t = ReportsText.of(context),
        c = Brand.colors(context);
    final source = breakdown == 'category' ? data.categories : data.accounts;
    final rows = source.where((row) => (row[kind] as int) > 0).toList()
      ..sort((a, b) => (b[kind] as int).compareTo(a[kind] as int));
    final total = rows.fold<int>(0, (sum, row) => sum + (row[kind] as int));
    final palette = [
      Theme.of(context).colorScheme.primary,
      c.income,
      c.transfer,
      c.expense,
      c.warning,
    ];
    String name(Map<String, dynamic> row) => breakdown == 'category'
        ? _categoryName(row['bucket'] as String, t)
        : row['bucket'] as String;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              final controls = [
                DropdownButtonFormField<String>(
                  initialValue: kind,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: t.transactionType),
                  items: [
                    DropdownMenuItem(value: 'expense', child: Text(s.expense)),
                    DropdownMenuItem(value: 'income', child: Text(s.income)),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => kind = v);
                  },
                ),
                DropdownButtonFormField<String>(
                  initialValue: breakdown,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: t.breakdown),
                  items: [
                    DropdownMenuItem(
                      value: 'category',
                      child: Text(s.category),
                    ),
                    DropdownMenuItem(value: 'account', child: Text(s.account)),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => breakdown = v);
                  },
                ),
              ];
              return box.maxWidth >= 330 &&
                      MediaQuery.textScalerOf(context).scale(14) <= 18
                  ? Row(
                      children: [
                        Expanded(child: controls[0]),
                        const SizedBox(width: 8),
                        Expanded(child: controls[1]),
                      ],
                    )
                  : Column(
                      children: [
                        controls[0],
                        const SizedBox(height: 8),
                        controls[1],
                      ],
                    );
            },
          ),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(child: Text(t.noBreakdown)),
            )
          else ...[
            const SizedBox(height: 20),
            SizedBox(
              height: 190,
              child: Semantics(
                label: rows
                    .map(
                      (row) =>
                          '${name(row)}: ${widget.money(row[kind] as int)}',
                    )
                    .join('; '),
                image: true,
                child: ExcludeSemantics(
                  child: PieChart(
                    PieChartData(
                      centerSpaceRadius: 52,
                      sectionsSpace: rows.length == 1 ? 0 : 2,
                      pieTouchData: PieTouchData(enabled: false),
                      sections: [
                        for (var i = 0; i < rows.length; i++)
                          PieChartSectionData(
                            value: (rows[i][kind] as int).toDouble(),
                            color: palette[i % palette.length],
                            radius: 28,
                            showTitle: false,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < rows.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.circle,
                      size: 12,
                      color: palette[i % palette.length],
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(name(rows[i]))),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '${widget.money(rows[i][kind] as int)}${hidden ? '' : ' · ${((rows[i][kind] as int) * 100 / total).toStringAsFixed(1)}%'}',
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
