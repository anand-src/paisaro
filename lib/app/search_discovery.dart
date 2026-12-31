import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import '../core/database.dart';
import '../core/money.dart';
import '../core/finance_insights.dart';
import '../l10n/app_localizations.dart';
import 'account_widgets.dart';
import 'design.dart';
import 'flows.dart';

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
    this.onBack,
    this.onExport,
  });
  final Ledger db;
  final bool hidden;
  final int revision;
  final List<Map<String, dynamic>> accounts, categories, labels;
  final String Function(String) categoryName, eventType;
  final FutureOr<void> Function(Map<String, dynamic>) onTransaction;
  final void Function(FilterDraft) onViewAll;
  final VoidCallback? onBack;
  final void Function(HistoryScope scope)? onExport;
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
    final result = await Navigator.push<FilterDraft>(
      context,
      MaterialPageRoute(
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
    if (result.range != null && result.range != range) {
      range = result.range!;
      period = DiscoveryPeriod.custom;
    }
    reload();
  }

  String periodTitle(DiscoveryPeriod value) => switch (value) {
    DiscoveryPeriod.thisMonth => s.thisMonth,
    DiscoveryPeriod.lastMonth => s.lastMonth,
    DiscoveryPeriod.thisWeek => s.thisWeek,
    DiscoveryPeriod.custom => s.customDateRange,
  };
  Future<void> _sort(int count) async {
    final picked = await Navigator.push<HistoryOrder>(
      context,
      MaterialPageRoute(
        builder: (_) => SortResultsPage(current: order, count: count),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      order = picked;
      rowLimit = 10;
    });
    reload();
  }

  void _clearFilters() {
    search.clear();
    setState(() {
      query = '';
      kind = null;
      account = null;
      category = null;
      label = null;
      minimum = null;
      maximum = null;
      period = DiscoveryPeriod.thisMonth;
      range = discoveryRange(period, DateTime.now());
      order = HistoryOrder.newest;
      rowLimit = 10;
    });
    reload();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final accountName =
        widget.accounts.where((a) => a['id'] == account).firstOrNull?['name']
            as String?;
    final kindLabel = kind == null
        ? s.all
        : kind == 'expense'
        ? s.expense
        : kind == 'income'
        ? s.income
        : s.transfer;
    return ListView(
      key: const PageStorageKey('discovery'),
      padding: const EdgeInsets.fromLTRB(21, 6, 21, 24),
      children: [
        AccountTopBar(
          title: s.search,
          onBack: widget.onBack,
          actionGlyph: 'gca7ef9f2d',
          actionLabel: s.filters,
          onAction: filters,
        ),
        const SizedBox(height: 6),
        GlassPanel(
          light: true,
          radius: 30,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: TextField(
            key: const ValueKey('discovery-search'),
            controller: search,
            focusNode: searchFocus,
            onChanged: changed,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => reload(),
            style: accountText(15, weight: FontWeight.w500),
            decoration: InputDecoration(
              hintText: s.searchTransactions,
              hintStyle: accountMuted(context, 15),
              prefixIcon: Padding(
                padding: const EdgeInsets.only(right: 10),
                child: GlassGlyph(
                  'gcffc45622',
                  size: 20,
                  color: accountMutedColor(context),
                ),
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 30,
                minHeight: 30,
              ),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: s.clearSearch,
                      onPressed: () {
                        search.clear();
                        changed('');
                      },
                      icon: const Icon(Icons.close, size: 19),
                    ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            PopupMenuButton<DiscoveryPeriod>(
              tooltip: 'Period',
              onSelected: choosePeriod,
              itemBuilder: (_) => [
                for (final p in DiscoveryPeriod.values)
                  PopupMenuItem(value: p, child: Text(periodTitle(p))),
              ],
              child: SearchFilterChip(label: periodTitle(period)),
            ),
            SearchFilterChip(label: kindLabel, onTap: filters),
            SearchFilterChip(
              label: accountName ?? s.allAccounts,
              onTap: filters,
            ),
            SearchFilterChip(
              label: s.viewAll,
              onTap: () {
                searchFocus.unfocus();
                widget.onViewAll(draft);
              },
            ),
          ],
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
            if ((waiting || failed) && rows.isEmpty) {
              return AsyncContentPlaceholder(
                failed: failed,
                onRetry: reload,
                child: const SizedBox(height: 260),
              );
            }
            if (rows.isEmpty) {
              return _EmptySearch(
                filtered: filtered,
                onClear: _clearFilters,
                onFilters: filters,
              );
            }
            final net = income - expense;
            final results = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 14),
                GlassPanel(
                  light: true,
                  radius: 23,
                  padding: const EdgeInsets.fromLTRB(18, 15, 18, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${s.netCash} · $count matches',
                        style: accountMuted(context, 12.5),
                      ),
                      const SizedBox(height: 5),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          widget.hidden
                              ? '••••'
                              : '${net < 0 ? '' : '+'}${rupees(net)}',
                          maxLines: 1,
                          style: accountText(
                            40,
                            weight: FontWeight.w600,
                            spacing: -1.9,
                          ),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              query.isEmpty
                                  ? (accountName ?? s.allAccounts)
                                  : query,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: accountMuted(context, 12),
                            ),
                          ),
                          Text(
                            periodTitle(period),
                            style: accountMuted(context, 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                AccountSectionTitle(
                  kind == 'expense'
                      ? 'Matching expenses'
                      : s.matchingTransactions(count),
                  action: orderTitle(order),
                  onAction: () => _sort(count),
                ),
                AccountGroup(
                  children: [
                    for (final row in rows)
                      SearchResultCell(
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
                  ],
                ),
                if (rows.length < count) ...[
                  const SizedBox(height: 10),
                  GlassAction(
                    text: s.loadMore,
                    onPressed: () {
                      rowLimit += 30;
                      reload();
                    },
                  ),
                ],
                if (widget.onExport != null) ...[
                  const SizedBox(height: 10),
                  GlassAction(
                    text: 'Export matches',
                    leading: const Icon(
                      Icons.file_download_outlined,
                      size: 20,
                      color: Colors.white,
                    ),
                    onPressed: () => widget.onExport!(scope),
                  ),
                ],
              ],
            );
            if (waiting || failed) {
              return AsyncContentPlaceholder(
                key: const ValueKey('search-pending'),
                failed: failed,
                onRetry: reload,
                child: results,
              );
            }
            return results;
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
}

class SearchResultCell extends StatelessWidget {
  const SearchResultCell({
    super.key,
    required this.row,
    required this.hidden,
    required this.categoryName,
    required this.eventType,
    required this.onTap,
  });
  final Map<String, dynamic> row;
  final bool hidden;
  final String Function(String) categoryName;
  final String Function(String) eventType;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final kind = row['kind'] as String? ?? 'expense';
    final value = hidden ? '••••' : rupees(row['amount'] as int? ?? 0);
    final signed = value == '••••'
        ? value
        : kind == 'expense'
        ? '−$value'
        : kind == 'income'
        ? '+$value'
        : value;
    final color = kind == 'income'
        ? GlassScope.of(context).positive
        : kind == 'expense'
        ? GlassScope.of(context).negative
        : accountMutedColor(context);
    final stamp = DateTime.fromMillisecondsSinceEpoch(row['stamp'] as int);
    final today = DateUtils.isSameDay(stamp, DateTime.now());
    final time = today
        ? TimeOfDay.fromDateTime(stamp).format(context)
        : MaterialLocalizations.of(context).formatMediumDate(stamp);
    final title = row['title'] as String? ?? eventType(kind);
    return AccountCell(
      title: categoryName(title),
      subtitle: '${row['account'] ?? ''} · $time',
      leadingWidget: Container(
        width: 37,
        height: 37,
        alignment: Alignment.center,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: GlassScope.of(context).ink.withValues(alpha: .06),
          borderRadius: BorderRadius.circular(13),
        ),
        child: CategoryGlyph(
          title,
          size:
              row['category_artwork'] != null || row['category_symbol'] != null
              ? 22
              : 34,
          artwork: row['category_artwork'] as String?,
          symbol: row['category_symbol'] as int?,
          tintOverride: row['category_tint'] is int
              ? Color(row['category_tint'] as int)
              : row['category_color'] is int
              ? Brand.categoryPalette[(row['category_color'] as int) % 5]
              : null,
          iconOverride: categoryIconFor(
            title,
            row['category_icon'] as int? ?? 0,
            Theme.of(context).colorScheme,
          ),
        ),
      ),
      trailing: Text(
        signed,
        maxLines: 1,
        style: accountText(
          14,
          weight: FontWeight.w600,
          color: color,
          spacing: -.28,
        ),
      ),
      onTap: onTap,
    );
  }
}

class _EmptySearch extends StatelessWidget {
  const _EmptySearch({
    required this.filtered,
    required this.onClear,
    required this.onFilters,
  });
  final bool filtered;
  final VoidCallback onClear, onFilters;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 68, 0, 24),
      child: Column(
        children: [
          Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: .08)),
            ),
            child: Center(
              child: Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      accountSkin(context).accent.withValues(alpha: .7),
                      accountSkin(context).accent.withValues(alpha: .16),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .14),
                  ),
                ),
                child: const Center(child: GlassGlyph('gcf25b6844', size: 38)),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            filtered ? 'No transactions found' : s.noTransactionsInPeriod,
            textAlign: TextAlign.center,
            style: accountText(24, weight: FontWeight.w600, spacing: -.8),
          ),
          const SizedBox(height: 7),
          Text(
            filtered
                ? 'Try a different word or widen the date range.'
                : s.noResults,
            textAlign: TextAlign.center,
            style: accountMuted(context, 13.5),
          ),
          const SizedBox(height: 18),
          if (filtered)
            GlassAction(
              text: 'Clear filters',
              leading: const GlassGlyph('g2c5c279f0', size: 19),
              onPressed: onClear,
            )
          else
            GlassAction(
              text: s.filters,
              leading: const GlassGlyph('gca7ef9f2d', size: 19),
              onPressed: onFilters,
            ),
        ],
      ),
    );
  }
}

class SortResultsPage extends StatefulWidget {
  const SortResultsPage({
    super.key,
    required this.current,
    required this.count,
  });
  final HistoryOrder current;
  final int count;

  @override
  State<SortResultsPage> createState() => _SortResultsPageState();
}

class _SortResultsPageState extends State<SortResultsPage> {
  late HistoryOrder order;

  @override
  void initState() {
    super.initState();
    order = widget.current;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final labels = {
      HistoryOrder.newest: s.newestFirst,
      HistoryOrder.oldest: s.oldestFirst,
      HistoryOrder.highest: s.highestFirst,
      HistoryOrder.lowest: s.lowestFirst,
      HistoryOrder.name: s.transactionName,
    };
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: 'Sort results',
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 18, 21, 24),
              children: [
                Center(
                  child: Container(
                    width: 118,
                    height: 118,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          accountSkin(context).accent.withValues(alpha: .55),
                          accountSkin(context).accent.withValues(alpha: .08),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: .12),
                      ),
                    ),
                    child: const Center(
                      child: GlassGlyph('g2c5c279f0', size: 42),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Choose an order',
                  textAlign: TextAlign.center,
                  style: accountText(28, weight: FontWeight.w600, spacing: -1),
                ),
                const SizedBox(height: 4),
                Text(
                  'Search results · ${widget.count} transactions',
                  textAlign: TextAlign.center,
                  style: accountMuted(context, 13.5),
                ),
                const SizedBox(height: 20),
                AccountGroup(
                  children: [
                    for (final value in HistoryOrder.values)
                      AccountCell(
                        title: labels[value]!,
                        leadingWidget: const Icon(Icons.sort, size: 18),
                        onTap: () => setState(() => order = value),
                        trailing: order == value
                            ? GlassGlyph(
                                'g832266c79',
                                size: 18,
                                color: accountLink(context),
                              )
                            : Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: .45),
                                  ),
                                ),
                              ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 6, 21, 12),
            child: GlassAction(
              text: 'Apply order',
              leading: const GlassGlyph('g34fcf2b4f', size: 20),
              onPressed: () => Navigator.pop(context, order),
            ),
          ),
        ],
      ),
    );
  }
}
