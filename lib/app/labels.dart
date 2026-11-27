import 'package:flutter/material.dart';

import '../core/database.dart';
import '../core/money.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';
import 'flows.dart';
import 'glass_icon.dart';
import 'overview.dart';
import 'label_editor.dart';
export 'label_editor.dart' show editLabel, labelIcons;

typedef LabelRow = Map<String, dynamic>;

class LabelsPage extends StatefulWidget {
  const LabelsPage({
    super.key,
    required this.db,
    required this.hidden,
    required this.category,
  });
  final Ledger db;
  final bool hidden;
  final String Function(String) category;
  @override
  State<LabelsPage> createState() => _LabelsPageState();
}

class _LabelsPageState extends State<LabelsPage> {
  bool overall = false, grid = false;
  late Future<List<LabelRow>> records;
  AppLocalizations get s => AppLocalizations.of(context);
  @override
  void initState() {
    super.initState();
    records = load();
  }

  Future<List<LabelRow>> load() async {
    final now = DateTime.now();
    final rows = await widget.db.labelOverview(
      start: overall ? null : DateTime(now.year, now.month),
      end: overall ? null : DateTime(now.year, now.month + 1),
    );
    final settings = await widget.db.query(
      "SELECT key,value FROM settings WHERE key LIKE 'label_icon_%'",
    );
    final icons = {
      for (final item in settings)
        item['key']: int.tryParse(item['value'] as String) ?? 0,
    };
    return [
      for (final row in rows)
        {...row, 'icon': icons['label_icon_${row['id']}'] ?? 0},
    ];
  }

  void reload() => setState(() {
    records = load();
  });
  Future<void> add() async {
    if (await editLabel(context, widget.db) && mounted) reload();
  }

  String money(int n) => widget.hidden ? '••••' : rupees(n);
  Future<void> open(LabelRow row) async {
    final now = DateTime.now();
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => LabelDetailsPage(
          db: widget.db,
          label: row,
          hidden: widget.hidden,
          category: widget.category,
          start: overall ? null : DateTime(now.year, now.month),
          end: overall ? null : DateTime(now.year, now.month + 1),
        ),
      ),
    );
    if (mounted) reload();
  }

  @override
  Widget build(BuildContext context) {
    final c = Brand.colors(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.labels),
        actions: [
          IconButton(
            tooltip: s.labelInfo,
            icon: const Icon(Icons.info_outline),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(s.labels),
                content: Text(s.labelInfoHelp),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(s.close),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: s.addLabel,
        onPressed: add,
        child: const GlassIcon(Icons.new_label_outlined, size: 38),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: false, label: Text(s.thisMonth)),
              ButtonSegment(value: true, label: Text(s.overall)),
            ],
            selected: {overall},
            onSelectionChanged: (v) {
              overall = v.single;
              reload();
            },
          ),
        ),
      ),
      body: FutureBuilder<List<LabelRow>>(
        future: records,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: FilledButton(onPressed: reload, child: Text(s.retry)),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final rows = snapshot.data!;
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${rows.length} ${rows.length == 1 ? s.labelSingular : s.labels}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      IconButton(
                        tooltip: grid ? s.listView : s.gridView,
                        onPressed: () => setState(() => grid = !grid),
                        icon: GlassIcon(
                          grid
                              ? Icons.view_list_outlined
                              : Icons.grid_view_outlined,
                          size: 30,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (rows.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: Icons.label_outline,
                    title: s.noLabelsYet,
                    message: s.labelInfoHelp,
                    action: FilledButton.icon(
                      onPressed: add,
                      icon: const Icon(Icons.add),
                      label: Text(s.addLabel),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver:
                      grid &&
                          MediaQuery.sizeOf(context).width >= 360 &&
                          MediaQuery.textScalerOf(context).scale(14) < 21
                      ? SliverGrid.builder(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisExtent:
                                    224 +
                                    (MediaQuery.textScalerOf(context)
                                                .scale(14) -
                                            14) *
                                        8,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                          itemCount: rows.length,
                          itemBuilder: (context, i) => card(rows[i], true, c),
                        )
                      : SliverList.separated(
                          itemCount: rows.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, i) => card(rows[i], false, c),
                        ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          );
        },
      ),
    );
  }

  Widget card(LabelRow row, bool tiled, PaisaroColors c) {
    final net = (row['income'] as int) - (row['expense'] as int);
    final glyph = GlassIcon(
      labelIcons[(row['icon'] as int? ?? 0).clamp(0, labelIcons.length - 1)],
      size: 44,
      tint: palette[(row['color'] as int).clamp(0, 4)],
    );
    final title = Text(
      row['name'] as String,
      maxLines: tiled ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    );
    final count = Text(
      '${row['n']} ${row['n'] == 1 ? s.transactionSingular : s.transactions}',
      style: TextStyle(fontSize: 12, color: c.muted),
    );
    final value = MoneyText(
      money(net),
      maxLines: 1,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: net < 0 ? c.expense : c.income,
      ),
    );
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => open(row),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: c.border),
            borderRadius: BorderRadius.circular(22),
          ),
          child: tiled
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    glyph,
                    const SizedBox(height: 8),
                    title,
                    count,
                    const Spacer(),
                    value,
                  ],
                )
              : Row(
                  children: [
                    glyph,
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [title, const SizedBox(height: 3), count],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(child: value),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Grouping changes presentation only; the scope inherited from Labels stays
/// explicit. Half-open local-calendar boundaries prevent midnight duplicates.
DateTime labelBucket(DateTime date, int period) => switch (period) {
  1 => DateTime(date.year, date.month, date.day - date.weekday + 1),
  2 => DateTime(date.year, date.month),
  3 => DateTime(date.year),
  _ => DateTime(date.year, date.month, date.day),
};

class LabelDetailsPage extends StatefulWidget {
  const LabelDetailsPage({
    super.key,
    required this.db,
    required this.label,
    required this.hidden,
    required this.category,
    this.start,
    this.end,
  });
  final Ledger db;
  final LabelRow label;
  final bool hidden;
  final String Function(String) category;
  final DateTime? start, end;
  @override
  State<LabelDetailsPage> createState() => _LabelDetailsPageState();
}

class _LabelDetailsPageState extends State<LabelDetailsPage> {
  late LabelRow label;
  late Future<(LabelRow, List<LabelRow>)> data;
  int period = 0, limit = 30;
  bool actionBusy = false;
  AppLocalizations get s => AppLocalizations.of(context);
  String money(int n) => widget.hidden ? '••••' : rupees(n);
  @override
  void initState() {
    super.initState();
    label = Map.of(widget.label);
    data = load();
  }

  Future<(LabelRow, List<LabelRow>)> load() async {
    final totals = await widget.db.labelTotals(
      label['id'] as int,
      widget.start ?? DateTime(1900),
      widget.end ?? DateTime(9999),
    );
    final rows = await widget.db.history(
      label: label['id'] as int,
      start: widget.start,
      end: widget.end,
      limit: limit,
    );
    return (totals, rows);
  }

  void reload() => setState(() {
    data = load();
  });
  Future<void> edit() async {
    if (await editLabel(context, widget.db, label) && mounted) {
      final rows = await widget.db.query('SELECT * FROM labels WHERE id=?', [
        label['id'],
      ]);
      if (mounted && rows.isNotEmpty) {
        label = rows.single;
        reload();
      }
    }
  }

  Future<bool> confirm(String title, String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.delete),
            ),
          ],
        ),
      ) ??
      false;
  Future<void> removeLabel() async {
    if (actionBusy ||
        !await confirm(s.deleteLabel, s.deleteLabelHelp) ||
        !mounted) {
      return;
    }
    setState(() => actionBusy = true);
    try {
      await widget.db.deleteLabel(label['id'] as int);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => actionBusy = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.failed)));
      }
    }
  }

  String eventType(String kind) => switch (kind) {
    'income' => s.income,
    'expense' => s.expense,
    'transfer' => s.transfer,
    'loan' => s.loanProceeds,
    'emi' => s.emi,
    'lend' => s.lent,
    'borrow' => s.borrowed,
    'received' || 'repaid' => s.repayment,
    _ => s.transfer,
  };
  Future<void> compose({LabelRow? event, bool duplicate = false}) async {
    if (actionBusy) return;
    setState(() => actionBusy = true);
    try {
      final accounts = await widget.db.rows(
        'SELECT * FROM accounts ORDER BY preferred DESC,id',
      );
      final categories = await widget.db.rows(
        'SELECT * FROM categories ORDER BY id',
      );
      final labels = await widget.db.rows('SELECT * FROM labels ORDER BY name');
      if (!mounted) return;
      if (!accounts.any((row) => row['archived'] == 0)) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.chooseAccount)));
        return;
      }
      final saved = await showPaisaroSheet<bool>(
        context: context,
        builder: (_) => TransactionComposer(
          db: widget.db,
          accounts: accounts,
          categories: categories,
          labels: labels,
          category: widget.category,
          event: event,
          duplicate: duplicate,
          initialLabel: label['id'] as int,
        ),
      );
      if (saved == true && mounted) reload();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.failed)));
      }
    } finally {
      if (mounted) setState(() => actionBusy = false);
    }
  }

  Future<void> details(LabelRow row) async {
    final tagIds = await widget.db.eventLabels(row['id'] as int);
    final labels = await widget.db.rows('SELECT * FROM labels ORDER BY name');
    if (!mounted) return;
    final action = await showPaisaroSheet<String>(
      context: context,
      builder: (_) => TransactionDetailsSheet(
        row: row,
        amount: money(row['amount'] as int),
        labels: labels.where((l) => tagIds.contains(l['id'])).toList(),
        category: widget.category,
        eventType: eventType,
      ),
    );
    if (!mounted) return;
    if (action == 'edit' || action == 'copy') {
      await compose(event: row, duplicate: action == 'copy');
    }
    if (action == 'delete' &&
        await confirm(s.deleteTransaction, s.deletePrompt)) {
      try {
        await widget.db.remove(row['id'] as int);
        if (mounted) reload();
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(s.failed)));
        }
      }
    }
  }

  String bucketTitle(DateTime date) {
    final local = MaterialLocalizations.of(context);
    return switch (period) {
      1 =>
        '${local.formatMediumDate(date)} – ${local.formatMediumDate(date.add(const Duration(days: 6)))}',
      2 => local.formatMonthYear(date),
      3 => local.formatYear(date),
      _ => local.formatMediumDate(date),
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = Brand.colors(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.labelDetails),
        actions: [
          IconButton(
            tooltip: s.addTransaction,
            onPressed: actionBusy ? null : compose,
            icon: const GlassIcon(Icons.add, size: 30),
          ),
          IconButton(
            tooltip: s.deleteLabel,
            onPressed: actionBusy ? null : removeLabel,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonalIcon(
                  onPressed: actionBusy ? null : edit,
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(s.edit),
                ),
              ),
              const SizedBox(height: 8),
              Tooltip(
                message: s.labelGroupingHelp,
                child: LayoutBuilder(
                  builder: (context, constraints) => Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final (i, title) in [
                        s.daily,
                        s.weekly,
                        s.monthly,
                        s.yearly,
                      ].indexed)
                        ChoiceChip(
                          label: Text(title),
                          selected: period == i,
                          showCheckmark: false,
                          onSelected: (_) => setState(() => period = i),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: FutureBuilder<(LabelRow, List<LabelRow>)>(
        future: data,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: FilledButton(onPressed: reload, child: Text(s.retry)),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final totals = snapshot.data!.$1, rows = snapshot.data!.$2;
          final groups = <DateTime, List<LabelRow>>{};
          for (final row in rows) {
            final bucket = labelBucket(
              DateTime.fromMillisecondsSinceEpoch(row['stamp'] as int),
              period,
            );
            groups.putIfAbsent(bucket, () => []).add(row);
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              Text(
                label['name'] as String,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Text(
                widget.start == null ? s.overall : s.thisMonth,
                style: TextStyle(color: c.muted),
              ),
              const SizedBox(height: 16),
              summary(totals, c),
              if (rows.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: EmptyState(
                    icon: Icons.label_outline,
                    title: s.noLabelTransactions,
                    message: s.labelAddHelp,
                    action: FilledButton.icon(
                      onPressed: actionBusy ? null : compose,
                      icon: const Icon(Icons.add),
                      label: Text(s.addTransaction),
                    ),
                  ),
                )
              else
                for (final group in groups.entries) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 24, bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            bucketTitle(group.key),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: c.muted,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Flexible(
                          child: MoneyText(
                            money(
                              group.value.fold<int>(
                                0,
                                (n, r) =>
                                    n +
                                    (r['kind'] == 'income'
                                        ? r['amount'] as int
                                        : r['kind'] == 'expense'
                                        ? -(r['amount'] as int)
                                        : 0),
                              ),
                            ),
                            maxLines: 1,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Panel(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 2,
                    ),
                    child: Column(
                      children: [
                        for (final row in group.value)
                          TransactionTile(
                            title: (row['note'] as String).trim().isEmpty
                                ? widget.category(
                                    row['title'] as String? ??
                                        eventType(row['kind'] as String),
                                  )
                                : row['note'] as String,
                            subtitle:
                                '${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch(row['stamp'] as int)))} · ${row['account']}${row['target'] == null ? '' : ' → ${row['target']}'}',
                            amount: money(row['amount'] as int),
                            kind: row['kind'] as String,
                            category: row['title'] as String? ?? 'Transfer',
                            typeLabel: label['name'] as String,
                            onTap: () => details(row),
                            showDivider: row != group.value.last,
                          ),
                      ],
                    ),
                  ),
                ],
              if (rows.length == limit)
                TextButton(
                  onPressed: () {
                    limit += 30;
                    reload();
                  },
                  child: Text(s.loadMore),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget summary(LabelRow r, PaisaroColors c) {
    final income = r['income'] as int, expense = r['expense'] as int;
    final sum = income + expense;
    Widget metric(String title, int amount, int count, Color color) =>
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color.withValues(alpha: .08),
            border: Border.all(color: color.withValues(alpha: .24)),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(color: color)),
              MoneyText(
                money(amount),
                style: TextStyle(
                  color: color,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$count ${count == 1 ? s.transactionSingular : s.transactions}',
                style: TextStyle(color: c.muted, fontSize: 12),
              ),
            ],
          ),
        );
    final incoming = metric(
      s.income,
      income,
      r['income_count'] as int,
      c.income,
    );
    final outgoing = metric(
      s.expense,
      expense,
      r['expense_count'] as int,
      c.expense,
    );
    return Panel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.total, style: TextStyle(color: c.muted)),
          MoneyText(
            money(income - expense),
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
          ),
          Text(
            '${r['n']} ${r['n'] == 1 ? s.transactionSingular : s.transactions}',
            style: TextStyle(color: c.muted, fontSize: 12),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 6,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (sum == 0)
                    Expanded(child: ColoredBox(color: c.border))
                  else ...[
                    if (income > 0)
                      Expanded(
                        flex: income,
                        child: ColoredBox(color: c.income),
                      ),
                    if (expense > 0)
                      Expanded(
                        flex: expense,
                        child: ColoredBox(color: c.expense),
                      ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) =>
                constraints.maxWidth < 260 ||
                    MediaQuery.textScalerOf(context).scale(14) > 20
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [incoming, const SizedBox(height: 10), outgoing],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: incoming),
                      const SizedBox(width: 10),
                      Expanded(child: outgoing),
                    ],
                  ),
          ),
          const SizedBox(height: 10),
          Text(s.labelNetHelp, style: TextStyle(fontSize: 11, color: c.muted)),
        ],
      ),
    );
  }
}
