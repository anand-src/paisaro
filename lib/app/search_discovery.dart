import 'dart:async';
import 'dart:math' as math;
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import 'package:flutter/material.dart';

import '../core/database.dart';
import '../core/money.dart';
import '../core/finance_insights.dart';
import '../core/csv_io.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';
import 'flows.dart';
import 'transaction_row.dart';

enum DiscoveryPeriod { thisMonth, lastMonth, thisWeek, custom }

DateTimeRange discoveryRange(DiscoveryPeriod period, DateTime now) =>
    switch (period) {
      DiscoveryPeriod.lastMonth => DateTimeRange(
        start: DateTime(now.year, now.month - 1),
        end: DateTime(now.year, now.month, 0),
      ),
      DiscoveryPeriod.thisWeek => DateTimeRange(
        start: DateTime(now.year, now.month, now.day - now.weekday + 1),
        end: DateTime(now.year, now.month, now.day - now.weekday + 7),
      ),
      _ => DateTimeRange(
        start: DateTime(now.year, now.month),
        end: DateTime(now.year, now.month + 1, 0),
      ),
    };

/// Calendar-based bins retain zero-activity days. Custom long ranges use at
/// most 32 equal-calendar-span bins; no interpolation or random chart values.
List<int> discoverySeries(
  List<Map<String, dynamic>> days,
  DateTimeRange range,
  String kind,
) {
  int serial(DateTime d) =>
      DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  final start = serial(range.start),
      length = serial(range.end) - serial(range.start) + 1;
  final bins = math.min(32, length);
  final values = List<int>.filled(bins, 0);
  for (final row in days) {
    final index = serial(DateTime.parse(row['day'] as String)) - start;
    if (index >= 0 && index < length) {
      values[index * bins ~/ length] += row[kind] as int;
    }
  }
  return values;
}

class SearchDiscoveryPage extends StatefulWidget {
  const SearchDiscoveryPage({
    super.key,
    required this.db,
    required this.hidden,
    required this.revision,
    required this.accounts,
    required this.categories,
    required this.labels,
    required this.categoryName,
    required this.eventType,
    required this.onTransaction,
    required this.onViewAll,
  });
  final Ledger db;
  final bool hidden;
  final int revision;
  final List<Map<String, dynamic>> accounts, categories, labels;
  final String Function(String) categoryName, eventType;
  final FutureOr<void> Function(Map<String, dynamic>) onTransaction;
  final void Function(FilterDraft) onViewAll;
  @override
  State<SearchDiscoveryPage> createState() => _SearchDiscoveryPageState();
}

class _SearchDiscoveryPageState extends State<SearchDiscoveryPage> {
  final search = TextEditingController();
  final searchFocus = FocusNode();
  Timer? debounce;
  DiscoveryPeriod period = DiscoveryPeriod.thisMonth;
  late DateTimeRange range;
  String query = '';
  String? kind;
  int? account, category, label;
  int? minimum, maximum;
  int rowLimit = 10;
  HistoryOrder order = HistoryOrder.newest;
  bool exporting = false;
  bool pending = false;
  (List<Map<String, dynamic>>, List<Map<String, dynamic>>)? lastLayout;
  late Future<(List<Map<String, dynamic>>, List<Map<String, dynamic>>)> data;
  AppLocalizations get s => AppLocalizations.of(context);
  @override
  void initState() {
    super.initState();
    range = discoveryRange(period, DateTime.now());
    data = load();
  }

  @override
  void didUpdateWidget(covariant SearchDiscoveryPage old) {
    super.didUpdateWidget(old);
    if (old.revision != widget.revision) {
      searchFocus.unfocus();
      data = load();
    }
  }

  @override
  void dispose() {
    debounce?.cancel();
    search.dispose();
    searchFocus.dispose();
    super.dispose();
  }

  DateTime get end =>
      DateTime(range.end.year, range.end.month, range.end.day + 1);
  FilterDraft get draft => FilterDraft(
    order: order,
    cleared: false,
    query: query,
    kind: kind,
    account: account,
    category: category,
    label: label,
    range: range,
    minimum: minimum,
    maximum: maximum,
  );
  bool get filtered =>
      query.isNotEmpty ||
      kind != null ||
      account != null ||
      category != null ||
      label != null ||
      minimum != null ||
      maximum != null;
  HistoryScope get scope => HistoryScope(
    query: query,
    kind: kind,
    account: account,
    category: category,
    label: label,
    start: range.start,
    end: end,
    minimum: minimum,
    maximum: maximum,
  );
  Future<(List<Map<String, dynamic>>, List<Map<String, dynamic>>)>
  load() async {
    final requestedScope = scope;
    final advanced =
        order != HistoryOrder.newest || minimum != null || maximum != null;
    final summaryFuture = widget.db.searchHistory(
      requestedScope,
      order: order,
      limit: advanced ? rowLimit : 0,
    );
    final results = await Future.wait([
      advanced
          ? Future.value(<Map<String, dynamic>>[])
          : widget.db.history(
              query: query,
              kind: kind,
              account: account,
              category: category,
              label: label,
              start: range.start,
              end: end,
              limit: rowLimit,
            ),
      widget.db.cashFlowDays(
        minimum: minimum,
        maximum: maximum,
        query: query,
        kind: kind,
        account: account,
        category: category,
        label: label,
        start: range.start,
        end: end,
      ),
      summaryFuture.then(
        (result) => [
          {'rows': result.rows, 'count': result.count},
        ],
      ),
    ]);
    final summary = results[2].first;
    final days = results[1];
    // Count all matches, not just the preview. Keep the time-series contract.
    return (
      advanced ? summary['rows'] as List<Map<String, dynamic>> : results[0],
      [
        ...days,
        {
          'day': requestedScope.start!.toIso8601String(),
          'income': 0,
          'expense': 0,
          'count': summary['count'],
        },
      ],
    );
  }

  void reload() {
    debounce?.cancel();
    setState(() {
      pending = false;
      data = load();
    });
  }

  void changed(String value) {
    debounce?.cancel();
    setState(() {
      query = value;
      rowLimit = 10;
      pending = true;
    });
    debounce = Timer(const Duration(milliseconds: 180), () {
      if (mounted) reload();
    });
  }

  Future<void> choosePeriod(DiscoveryPeriod value) async {
    DateTimeRange? selected;
    if (value == DiscoveryPeriod.custom) {
      selected = await showDateRangePicker(
        context: context,
        initialDateRange: range,
        firstDate: DateTime(1900),
        lastDate: DateTime(2100, 12, 31),
      );
      if (selected == null || !mounted) return;
    }
    period = value;
    range = selected ?? discoveryRange(value, DateTime.now());
    reload();
  }

  Future<void> filters() async {
    searchFocus.unfocus();
    final result = await showPaisaroSheet<FilterDraft>(
      context: context,
      builder: (_) => FiltersSheet(
        query: query,
        kind: kind,
        account: account,
        category: category,
        label: label,
        range: range,
        minimum: minimum,
        maximum: maximum,
        accounts: widget.accounts,
        categories: widget.categories,
        labels: widget.labels,
        categoryName: widget.categoryName,
      ),
    );
    if (result == null || !mounted) return;
    query = result.query;
    search.text = query;
    kind = result.kind;
    account = result.account;
    category = result.category;
    label = result.label;
    minimum = result.minimum;
    maximum = result.maximum;
    rowLimit = 10;
    if (result.range != null) {
      range = result.range!;
      period = DiscoveryPeriod.custom;
    } else {
      period = DiscoveryPeriod.thisMonth;
      range = discoveryRange(period, DateTime.now());
    }
    reload();
  }

  String periodTitle(DiscoveryPeriod value) => switch (value) {
    DiscoveryPeriod.thisMonth => s.thisMonth,
    DiscoveryPeriod.lastMonth => s.lastMonth,
    DiscoveryPeriod.thisWeek => s.thisWeek,
    DiscoveryPeriod.custom => s.customDateRange,
  };
  Future<void> exportMatching() async {
    if (exporting) return;
    final current = scope, currentOrder = order;
    setState(() => exporting = true);
    try {
      final result = await widget.db.searchHistory(
        current,
        order: currentOrder,
        limit: -1,
      );
      if (!mounted) return;
      final bytes = Uint8List.fromList(
        utf8.encode(exportHistoryRows(result.rows)),
      );
      await FilePicker.saveFile(
        dialogTitle: s.exportCsv,
        fileName: 'paisaro-search.csv',
        bytes: bytes,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.failed)));
      }
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Brand.colors(context);
    return ListView(
      key: const PageStorageKey('discovery'),
      padding: EdgeInsets.fromLTRB(16, 16, 16, Brand.bottomClearance(context)),
      children: [
        TextField(
          key: const ValueKey('discovery-search'),
          controller: search,
          focusNode: searchFocus,
          onChanged: changed,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => reload(),
          decoration: InputDecoration(
            hintText: s.searchTransactions,
            prefixIcon: const Icon(Icons.search, size: 22),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (query.isNotEmpty)
                  IconButton(
                    tooltip: s.clearSearch,
                    onPressed: () {
                      search.clear();
                      changed('');
                    },
                    icon: const Icon(Icons.close, size: 20),
                  ),
                IconButton(
                  tooltip: s.filters,
                  onPressed: filters,
                  icon: Badge(
                    isLabelVisible: filtered,
                    child: const Icon(Icons.tune_outlined, size: 22),
                  ),
                ),
              ],
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
          ),
        ),
        const SizedBox(height: 24),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: exporting ? null : exportMatching,
            icon: const Icon(Icons.ios_share_outlined, size: 18),
            label: Text(s.exportCsv),
          ),
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: [
            Text(
              s.overview,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
            ),
            Semantics(
              container: true,
              button: true,
              child: PopupMenuButton<DiscoveryPeriod>(
                tooltip: s.period,
                initialValue: period,
                onSelected: choosePeriod,
                itemBuilder: (_) => [
                  for (final value in DiscoveryPeriod.values)
                    PopupMenuItem(
                      value: value,
                      child: Text(periodTitle(value)),
                    ),
                ],
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: 48,
                    maxWidth: MediaQuery.sizeOf(context).width - 32,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          periodTitle(period),
                          maxLines: 2,
                          style: TextStyle(fontSize: 13, color: c.muted),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.expand_more, size: 18, color: c.muted),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (period == DiscoveryPeriod.custom)
          Text(
            '${MaterialLocalizations.of(context).formatShortDate(range.start)} – ${MaterialLocalizations.of(context).formatShortDate(range.end)}',
            style: TextStyle(color: c.muted, fontSize: 12),
          ),
        FutureBuilder<(List<Map<String, dynamic>>, List<Map<String, dynamic>>)>(
          future: data,
          builder: (context, snapshot) {
            final waiting =
                pending || snapshot.connectionState != ConnectionState.done;
            final failed = !waiting && snapshot.hasError;
            if (!waiting && !failed && snapshot.hasData) {
              lastLayout = snapshot.data;
            }
            final layout =
                lastLayout ??
                (<Map<String, dynamic>>[], <Map<String, dynamic>>[]);
            final rows = layout.$1, days = layout.$2;
            final income = days.fold<int>(
              0,
              (sum, row) => sum + (row['income'] as int),
            );
            final expense = days.fold<int>(
              0,
              (sum, row) => sum + (row['expense'] as int),
            );
            final count =
                days
                        .where((day) => day.containsKey('count'))
                        .firstOrNull?['count']
                    as int? ??
                rows.length;
            final content = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                Panel(
                  padding: EdgeInsets.zero,
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final incoming = metric(
                        s.income,
                        income,
                        discoverySeries(days, range, 'income'),
                        c.income,
                      );
                      final outgoing = metric(
                        s.expenses,
                        expense,
                        discoverySeries(days, range, 'expense'),
                        c.expense,
                      );
                      final net = Tooltip(
                        message: s.filteredNetHelp,
                        child: metric(
                          s.netBalance,
                          income - expense,
                          const [],
                          c.transfer,
                        ),
                      );
                      double width(int value) {
                        final measure = TextPainter(
                          text: TextSpan(
                            text: widget.hidden ? '••••' : rupees(value),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          textDirection: Directionality.of(context),
                          textScaler: MediaQuery.textScalerOf(context),
                        )..layout();
                        return measure.width;
                      }

                      final long =
                          math.max(
                            math.max(width(income), width(expense)),
                            width(income - expense),
                          ) >
                          (box.maxWidth - 24) / 3 - 28;
                      return MediaQuery.textScalerOf(context).scale(14) > 21 ||
                              long
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                incoming,
                                const SizedBox(height: 10),
                                outgoing,
                                const SizedBox(height: 10),
                                net,
                              ],
                            )
                          : Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: incoming),
                                const SizedBox(width: 12),
                                Expanded(child: outgoing),
                                const SizedBox(width: 12),
                                Expanded(child: net),
                              ],
                            );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  children: [
                    Text(
                      s.matchingTransactions(count),
                      style: Brand.sectionTitle,
                    ),
                    Semantics(
                      container: true,
                      button: true,
                      child: PopupMenuButton<HistoryOrder>(
                        initialValue: order,
                        onSelected: (value) {
                          order = value;
                          rowLimit = 10;
                          reload();
                        },
                        itemBuilder: (_) => [
                          for (final value in HistoryOrder.values)
                            PopupMenuItem(
                              value: value,
                              child: Text(orderTitle(value)),
                            ),
                        ],
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Text(
                            orderTitle(order),
                            style: TextStyle(color: c.muted, fontSize: 12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.transactions,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        FocusScope.of(context).unfocus();
                        widget.onViewAll(draft);
                      },
                      child: Text(s.viewAll),
                    ),
                  ],
                ),
                if (rows.isEmpty)
                  EmptyState(
                    icon: Icons.search_outlined,
                    title: filtered ? s.noMatches : s.noTransactionsInPeriod,
                    message: filtered ? s.noResults : null,
                    action: filtered
                        ? TextButton(
                            onPressed: () {
                              search.clear();
                              query = '';
                              kind = null;
                              account = null;
                              category = null;
                              label = null;
                              minimum = null;
                              maximum = null;
                              reload();
                            },
                            child: Text(s.clear),
                          )
                        : null,
                  )
                else
                  for (final row in rows)
                    TransactionRow(
                      row: row,
                      hidden: widget.hidden,
                      categoryName: widget.categoryName,
                      eventType: widget.eventType,
                      onTap: () async {
                        searchFocus.unfocus();
                        await widget.onTransaction(row);
                        if (mounted) searchFocus.unfocus();
                      },
                    ),
                if (rows.length < count)
                  OutlinedButton(
                    onPressed: () {
                      rowLimit += 30;
                      reload();
                    },
                    child: Text(s.loadMore),
                  ),
              ],
            );
            return waiting || failed
                ? AsyncContentPlaceholder(
                    key: const ValueKey('search-pending'),
                    failed: failed,
                    onRetry: reload,
                    child: content,
                  )
                : content;
          },
        ),
      ],
    );
  }

  String orderTitle(HistoryOrder value) => switch (value) {
    HistoryOrder.newest => s.newestFirst,
    HistoryOrder.oldest => s.oldestFirst,
    HistoryOrder.highest => s.highestFirst,
    HistoryOrder.lowest => s.lowestFirst,
    HistoryOrder.name => s.transactionName,
  };

  Widget metric(String title, int amount, List<int> series, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Brand.colors(context).surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
          const SizedBox(height: 6),
          MoneyText(
            widget.hidden ? '••••' : rupees(amount),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          if (widget.hidden || series.isEmpty)
            const SizedBox(height: 30)
          else
            Semantics(
              label: '$title · ${s.periodTrend}',
              image: true,
              child: SizedBox(
                height: 30,
                width: double.infinity,
                child: CustomPaint(painter: CashFlowSparkline(series, color)),
              ),
            ),
        ],
      ),
    );
  }
}

class CashFlowSparkline extends CustomPainter {
  CashFlowSparkline(this.values, this.color);
  final List<int> values;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final maxValue = values.fold<int>(0, math.max);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? size.width / 2
          : i * size.width / (values.length - 1);
      final y =
          size.height -
          2 -
          (maxValue == 0 ? 0 : values[i] / maxValue * (size.height - 4));
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    if (values.length == 1) {
      canvas.drawCircle(
        Offset(
          size.width / 2,
          size.height - 2 - (maxValue == 0 ? 0 : size.height - 4),
        ),
        2,
        Paint()..color = color,
      );
    } else {
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CashFlowSparkline old) =>
      old.values != values || old.color != color;
}
