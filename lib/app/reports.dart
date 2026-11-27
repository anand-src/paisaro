import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../core/database.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';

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
  int? account;
  late Future<List<Map<String, dynamic>>> records;
  Future<List<Map<String, dynamic>>> load() => widget.db.report(
    group,
    range.start,
    DateTime(range.end.year, range.end.month, range.end.day + 1),
    account: account,
  );
  void reload() => setState(() => records = load());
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
    final s = AppLocalizations.of(context),
        m = MaterialLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.reports)),
      body: ListView(
        padding: Brand.inset,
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
            initialValue: 0,
            isExpanded: true,
            decoration: InputDecoration(labelText: s.account),
            items: [
              DropdownMenuItem(value: 0, child: Text(s.all)),
              for (final a in widget.accounts)
                DropdownMenuItem(value: a['id'] as int, child: Text(a['name'])),
            ],
            onChanged: (v) {
              account = v == 0 ? null : v;
              reload();
            },
          ),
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
          FutureBuilder(
            future: records,
            builder: (ctx, snap) {
              if (snap.hasError) return Text(s.failed);
              if (!snap.hasData) return const LinearProgressIndicator();
              final rows = snap.data!;
              final income = rows.fold<int>(
                    0,
                    (sum, r) => sum + (r['income'] as int),
                  ),
                  expense = rows.fold<int>(
                    0,
                    (sum, r) => sum + (r['expense'] as int),
                  );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final p in {
                            s.income: income,
                            s.expense: expense,
                            s.netCash: income - expense,
                          }.entries)
                            FinancialMetric(
                              label: p.key,
                              value: widget.money(p.value),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (rows.isEmpty)
                    EmptyState(
                      icon: Icons.analytics_outlined,
                      title: s.noResults,
                    ),
                  if (rows.isNotEmpty && income + expense > 0) ...[
                    const SizedBox(height: 8),
                    Semantics(
                      container: true,
                      label: rows
                          .map(
                            (r) =>
                                '${r['bucket']}: ${s.income} ${widget.money(r['income'])}, ${s.expense} ${widget.money(r['expense'])}',
                          )
                          .join('; '),
                      child: ExcludeSemantics(
                        child: SizedBox(
                          height: 220,
                          child: BarChart(
                            BarChartData(
                              maxY:
                                  (rows
                                              .map(
                                                (r) =>
                                                    (r['income'] as int) >
                                                        (r['expense'] as int)
                                                    ? (r['income'] as int)
                                                    : (r['expense'] as int),
                                              )
                                              .reduce((a, b) => a > b ? a : b) *
                                          1.2)
                                      .toDouble(),
                              alignment: BarChartAlignment.spaceAround,
                              barTouchData: BarTouchData(enabled: false),
                              gridData: const FlGridData(show: false),
                              borderData: FlBorderData(show: false),
                              titlesData: FlTitlesData(
                                leftTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                topTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                rightTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 28,
                                    getTitlesWidget: (value, meta) {
                                      final index = value.toInt();
                                      if (index < 0 ||
                                          index >= rows.length ||
                                          index % 2 == 1) {
                                        return const SizedBox.shrink();
                                      }
                                      final bucket = rows[index]['bucket']
                                          .toString();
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
                                        _ => '${index + 1}',
                                      };
                                      return Text(
                                        label,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall,
                                      );
                                    },
                                  ),
                                ),
                              ),
                              barGroups: [
                                for (var i = 0; i < rows.length; i++)
                                  BarChartGroupData(
                                    x: i,
                                    barsSpace: 2,
                                    barRods: [
                                      BarChartRodData(
                                        toY: (rows[i]['income'] as int)
                                            .toDouble(),
                                        width: 7,
                                        color: Brand.incomeOf(context),
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                      BarChartRodData(
                                        toY: (rows[i]['expense'] as int)
                                            .toDouble(),
                                        width: 7,
                                        color: Brand.expenseOf(context),
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Wrap(
                      spacing: 12,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.circle,
                              size: 12,
                              color: Brand.incomeOf(context),
                            ),
                            const SizedBox(width: 4),
                            Text(s.income),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.circle,
                              size: 12,
                              color: Brand.expenseOf(context),
                            ),
                            const SizedBox(width: 4),
                            Text(s.expense),
                          ],
                        ),
                      ],
                    ),
                  ],
                  for (final r in rows)
                    ListTile(
                      title: Text(
                        group == 'category'
                            ? widget.category(r['bucket'])
                            : r['bucket'],
                      ),
                      subtitle: Text(
                        '${s.income}  ${widget.money(r['income'])} · ${s.expense}  ${widget.money(r['expense'])}',
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
