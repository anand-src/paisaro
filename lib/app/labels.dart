import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/database.dart';
import '../core/money.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';
import 'flows.dart';
import 'overview.dart';
import 'label_editor.dart';

import 'package:paisaro_glass/paisaro_glass.dart';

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
  bool overall = false, grid = true;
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
    final skin = GlassScope.of(context).skin;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassCanvas(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _labelTopBar(
                  context,
                  title: s.labels,
                  onBack: () => Navigator.maybePop(context),
                  onAdd: add,
                  addLabel: s.addLabel,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: _LabelSegment(
                  grid: grid,
                  onGrid: () => setState(() => grid = true),
                  onList: () => setState(() => grid = false),
                  gridLabel: s.gridView,
                  listLabel: s.listView,
                ),
              ),
              Expanded(
                child: FutureBuilder<List<LabelRow>>(
                  future: records,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: FilledButton(
                          onPressed: reload,
                          child: Text(s.retry),
                        ),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final rows = snapshot.data!;
                    if (rows.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: GlassPanel(
                            light: true,
                            radius: 23,
                            padding: const EdgeInsets.all(20),
                            child: EmptyState(
                              icon: Icons.label_outline,
                              title: s.noLabelsYet,
                              message: s.labelInfoHelp,
                            ),
                          ),
                        ),
                      );
                    }
                    return CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: _labelPart(
                              context,
                              grid ? s.labels : s.thisMonth,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (final (i, entry) in [
                                    (false, s.thisMonth),
                                    (true, s.overall),
                                  ].indexed) ...[
                                    if (i > 0) const SizedBox(width: 10),
                                    GlassTap(
                                      label: entry.$2,
                                      selected: overall == entry.$1,
                                      onTap: () {
                                        if (overall == entry.$1) return;
                                        overall = entry.$1;
                                        reload();
                                      },
                                      child: Text(
                                        entry.$2,
                                        style: glassText(
                                          12.5,
                                          weight: FontWeight.w500,
                                          color: overall == entry.$1
                                              ? GlassScope.of(context).link
                                              : GlassScope.of(context)
                                                    .secondaryInk,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (grid)
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            sliver: SliverGrid.builder(
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount:
                                        MediaQuery.sizeOf(context).width <
                                                340 ||
                                            MediaQuery.textScalerOf(context)
                                                    .scale(14) >
                                                21
                                        ? 1
                                        : 2,
                                    mainAxisExtent:
                                        166 +
                                        (MediaQuery.textScalerOf(context)
                                                    .scale(14) -
                                                14) *
                                            8,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                  ),
                              itemCount: rows.length,
                              itemBuilder: (context, i) =>
                                  card(rows[i], true, c, shine: i == 0),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            sliver: SliverToBoxAdapter(
                              child: GlassPanel(
                                light: true,
                                radius: 23,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 3,
                                ),
                                child: Column(
                                  children: [
                                    for (var i = 0; i < rows.length; i++) ...[
                                      if (i > 0)
                                        Divider(
                                          height: 1,
                                          indent: 49,
                                          color: Colors.white.withValues(
                                            alpha: 0.09,
                                          ),
                                        ),
                                      _labelCell(context, rows[i], c),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
                            child: Text(
                              s.labelNetHelp,
                              style: glassText(
                                12.5,
                                family: 'Inter',
                                color: GlassScope.of(context).secondaryInk,
                                spacing: 0.01,
                              ),
                            ),
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 24)),
                      ],
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                child: SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: FloatingActionButton.extended(
                    heroTag: 'labels-add',
                    onPressed: add,
                    backgroundColor: skin.accent,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                    icon: const GlassGlyph('gfef0672f0', size: 20),
                    label: Text(
                      s.addLabel,
                      style: glassText(
                        16,
                        family: 'DM',
                        weight: FontWeight.w600,
                        spacing: -0.3,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget card(LabelRow row, bool tiled, PaisaroColors c, {bool shine = false}) {
    final net = (row['income'] as int) - (row['expense'] as int);
    final glyph = GroupGlyph(
      artwork: row['artwork'],
      icon:
          labelIcons[((row['symbol'] ?? row['icon'] ?? 0) as int).clamp(
            0,
            labelIcons.length - 1,
          )],
      size: 20,
      color: row['tint'] == null ? palette[row['color']] : Color(row['tint']),
    );
    final title = Text(
      row['name'] as String,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: glassText(15, weight: FontWeight.w600),
    );
    final count = Text(
      '${row['n']} ${row['n'] == 1 ? s.transactionSingular : s.transactions}',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: glassText(
        12.5,
        family: 'Inter',
        color: GlassScope.of(context).secondaryInk,
      ),
    );
    final value = MoneyText(
      money(net),
      maxLines: 1,
      style: glassText(
        18,
        weight: FontWeight.w600,
        spacing: -0.5,
        color: net < 0
            ? GlassScope.of(context).ink
            : GlassScope.of(context).positive,
      ),
    );
    return GlassTap(
      label: row['name'] as String,
      onTap: () => open(row),
      child: GlassPanel(
        light: true,
        shine: shine,
        radius: 23,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 37,
                  height: 37,
                  decoration: BoxDecoration(
                    color:
                        (row['tint'] == null
                                ? palette[row['color']]
                                : Color(row['tint']))
                            .withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.047),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.14),
                        blurRadius: 1,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Center(child: glyph),
                ),
                const Spacer(),
                const GlassGlyph('g2e8105f73', size: 16),
              ],
            ),
            const SizedBox(height: 12),
            title,
            count,
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: value,
            ),
          ],
        ),
      ),
    );
  }

  Widget _labelCell(BuildContext context, LabelRow row, PaisaroColors c) {
    final net = (row['income'] as int) - (row['expense'] as int);
    return GlassTap(
      label: row['name'] as String,
      onTap: () => open(row),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 62),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            children: [
              Container(
                width: 37,
                height: 37,
                decoration: BoxDecoration(
                  color:
                      (row['tint'] == null
                              ? palette[row['color']]
                              : Color(row['tint']))
                          .withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.047),
                  ),
                ),
                child: Center(
                  child: GroupGlyph(
                    artwork: row['artwork'],
                    icon:
                        labelIcons[((row['symbol'] ?? row['icon'] ?? 0) as int)
                            .clamp(0, labelIcons.length - 1)],
                    size: 20,
                    color: row['tint'] == null
                        ? palette[row['color']]
                        : Color(row['tint']),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row['name'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: glassText(14, weight: FontWeight.w600),
                    ),
                    Text(
                      '${row['n']} ${row['n'] == 1 ? s.transactionSingular : s.transactions}',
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
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: MoneyText(
                    money(net),
                    maxLines: 1,
                    style: glassText(
                      14,
                      weight: FontWeight.w600,
                      color: net < 0
                          ? GlassScope.of(context).ink
                          : GlassScope.of(context).positive,
                    ),
                  ),
                ),
              ),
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
  int period = 0, limit = 30, monthOffset = 0;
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
      scopeStart ?? DateTime(1900),
      scopeEnd ?? DateTime(9999),
    );
    final rows = await widget.db.history(
      label: label['id'] as int,
      start: scopeStart,
      end: scopeEnd,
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
      bool posted = false;
      LabelRow? viewSaved;
      final saved = await showPaisaroSheet<bool>(
        context: context,
        builder: (_) => TransactionComposer(
          onPosted: () => posted = true,
          onViewSaved: (row) => viewSaved = row,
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
      if ((posted || saved == true) && mounted) reload();
      if (mounted && viewSaved != null) await details(viewSaved!);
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

  DateTime? get scopeStart => widget.start == null
      ? null
      : DateTime(widget.start!.year, widget.start!.month + monthOffset);
  DateTime? get scopeEnd => widget.end == null
      ? null
      : DateTime(widget.end!.year, widget.end!.month + monthOffset);

  void shiftMonth(int delta) {
    if (widget.start == null) return;
    monthOffset += delta;
    reload();
  }

  @override
  Widget build(BuildContext context) {
    final c = Brand.colors(context);
    final skin = GlassScope.of(context).skin;
    final locale = Localizations.localeOf(context).toLanguageTag();
    Widget circle(String glyph, String label, VoidCallback? onTap) =>
        SizedBox.square(
          dimension: 44,
          child: Center(
            child: GlassTap(
              label: label,
              onTap: onTap,
              child: GlassPanel(
                light: true,
                radius: 30,
                padding: EdgeInsets.zero,
                child: SizedBox.square(
                  dimension: 37,
                  child: Center(child: GlassGlyph(glyph, size: 18)),
                ),
              ),
            ),
          ),
        );
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassCanvas(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SizedBox(
                  height: 55,
                  child: Row(
                    children: [
                      circle(
                        'g7bd42deba',
                        MaterialLocalizations.of(context).backButtonTooltip,
                        () => Navigator.maybePop(context),
                      ),
                      Expanded(
                        child: Text(
                          s.labelDetails,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: glassText(
                            18,
                            weight: FontWeight.w600,
                            spacing: -0.55,
                          ),
                        ),
                      ),
                      circle(
                        'ga13ee92f9',
                        s.editLabel,
                        actionBusy ? null : edit,
                      ),
                      Tooltip(
                        message: s.deleteLabel,
                        child: GlassTap(
                          label: s.deleteLabel,
                          onTap: actionBusy ? null : removeLabel,
                          child: GlassPanel(
                            light: true,
                            radius: 30,
                            padding: EdgeInsets.zero,
                            child: SizedBox.square(
                              dimension: 37,
                              child: Center(
                                child: Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: GlassScope.of(context).secondaryInk,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: FutureBuilder<(LabelRow, List<LabelRow>)>(
                  future: data,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: FilledButton(
                          onPressed: reload,
                          child: Text(s.retry),
                        ),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final totals = snapshot.data!.$1, rows = snapshot.data!.$2;
                    final groups = <DateTime, List<LabelRow>>{};
                    for (final row in rows) {
                      final bucket = labelBucket(
                        DateTime.fromMillisecondsSinceEpoch(
                          row['stamp'] as int,
                        ),
                        period,
                      );
                      groups.putIfAbsent(bucket, () => []).add(row);
                    }
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton(
                            onPressed: actionBusy ? null : edit,
                            child: Text(s.edit),
                          ),
                        ),
                        const SizedBox(height: 8),
                        GlassPanel(
                          light: true,
                          radius: 27,
                          padding: const EdgeInsets.all(4),
                          child: Wrap(
                            spacing: 2,
                            runSpacing: 2,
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
                                  backgroundColor: Colors.transparent,
                                  selectedColor: skin.accent,
                                  side: BorderSide.none,
                                  shape: const StadiumBorder(),
                                  labelStyle: glassText(
                                    12.5,
                                    color: period == i
                                        ? Colors.white
                                        : GlassScope.of(context).light
                                        ? GlassScope.of(context).mutedInk
                                        : const Color(0xFFD0CBD2),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            circle(
                              'g7bd42deba',
                              s.previousMonth,
                              widget.start == null
                                  ? null
                                  : () => shiftMonth(-1),
                            ),
                            Expanded(
                              child: Text(
                                scopeStart == null
                                    ? s.overall
                                    : DateFormat.yMMMM(locale)
                                          .format(scopeStart!),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: glassText(15, weight: FontWeight.w600),
                              ),
                            ),
                            Transform.flip(
                              flipX: true,
                              child: circle(
                                'g7bd42deba',
                                s.nextMonth,
                                widget.start == null
                                    ? null
                                    : () => shiftMonth(1),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        summary({...label, ...totals}, c),
                        const SizedBox(height: 6),
                        Padding(
                          padding: const EdgeInsets.only(left: 2, top: 16),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  s.labelActivity,
                                  style: glassText(
                                    16,
                                    weight: FontWeight.w600,
                                    spacing: -0.45,
                                  ),
                                ),
                              ),
                              Text(
                                scopeStart == null
                                    ? s.overall
                                    : DateFormat.MMMM(locale)
                                          .format(scopeStart!),
                                style: glassText(
                                  12.5,
                                  weight: FontWeight.w500,
                                  color: GlassScope.of(context).link,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (rows.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Center(
                              child: EmptyState(
                                icon: Icons.receipt_long_outlined,
                                title: s.noLabelTransactions,
                                message: s.labelAddHelp,
                              ),
                            ),
                          )
                        else
                          for (final group in groups.entries) ...[
                            Padding(
                              padding: const EdgeInsets.only(
                                top: 20,
                                bottom: 8,
                                left: 2,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      bucketTitle(group.key),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: glassText(
                                        12.5,
                                        family: 'Inter',
                                        color: GlassScope.of(context)
                                            .secondaryInk,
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
                                      style: glassText(
                                        13,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            GlassPanel(
                              light: true,
                              radius: 23,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 2,
                              ),
                              child: Column(
                                children: [
                                  for (final row in group.value)
                                    TransactionTile(
                                      title:
                                          (row['note'] as String).trim().isEmpty
                                          ? widget.category(
                                              row['title'] as String? ??
                                                  eventType(
                                                    row['kind'] as String,
                                                  ),
                                            )
                                          : row['note'] as String,
                                      subtitle:
                                          '${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch(row['stamp'] as int)))} · ${row['account']}${row['target'] == null ? '' : ' → ${row['target']}'}',
                                      amount: money(row['amount'] as int),
                                      kind: row['kind'] as String,
                                      category:
                                          row['title'] as String? ?? 'Transfer',
                                      typeLabel: label['name'] as String,
                                      onTap: () => details(row),
                                      showDivider: row != group.value.last,
                                    ),
                                ],
                              ),
                            ),
                          ],
                        if (rows.length == limit)
                          Center(
                            child: TextButton(
                              onPressed: () {
                                limit += 30;
                                reload();
                              },
                              child: Text(s.loadMore),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                child: Tooltip(
                  message: s.addTransaction,
                  child: GlassAction(
                    text: s.addTransaction,
                    leading: const GlassGlyph('gfef0672f0', size: 20),
                    onPressed: actionBusy ? null : compose,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget summary(LabelRow r, PaisaroColors c) {
    final skin = GlassScope.of(context).skin;
    final income = r['income'] as int, expense = r['expense'] as int;
    final net = income - expense;
    Widget metric(String title, int amount, int count) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$title · $count',
          style: glassText(
            12.5,
            family: 'Inter',
            color: GlassScope.of(context).secondaryInk,
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: MoneyText(
            money(amount),
            maxLines: 1,
            style: glassText(16.5, weight: FontWeight.w600, spacing: -0.35),
          ),
        ),
      ],
    );
    return GlassPanel(
      light: true,
      shine: true,
      radius: 23,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 37,
                height: 37,
                decoration: BoxDecoration(
                  color:
                      (r['tint'] == null
                              ? palette[r['color']]
                              : Color(r['tint']))
                          .withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.047),
                  ),
                ),
                child: Center(
                  child: GroupGlyph(
                    artwork: r['artwork'],
                    icon:
                        labelIcons[((r['symbol'] ?? r['icon'] ?? 0) as int)
                            .clamp(0, labelIcons.length - 1)],
                    size: 20,
                    color: r['tint'] == null
                        ? palette[r['color']]
                        : Color(r['tint']),
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r['name'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: glassText(15, weight: FontWeight.w600),
                    ),
                    Text(
                      '${r['n']} ${r['n'] == 1 ? s.transactionSingular : s.transactions}',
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
              Container(
                height: 25,
                constraints: const BoxConstraints(maxWidth: 150),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: skin.accent.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(50),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.047),
                  ),
                ),
                child: Center(
                  widthFactor: 1,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${s.netBalance} · ',
                          style: glassText(
                            11.4,
                            weight: FontWeight.w600,
                            color: GlassScope.of(context).link,
                          ),
                        ),
                        Text(
                          money(net),
                          style: glassText(
                            11.4,
                            weight: FontWeight.w600,
                            color: GlassScope.of(context).link,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Divider(
              height: 1,
              color: Colors.white.withValues(alpha: 0.075),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: metric(s.income, income, r['income_count'] as int),
                  ),
                  Container(
                    width: 1,
                    color: Colors.white.withValues(alpha: 0.075),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 16),
                      child: metric(
                        s.expenses,
                        expense,
                        r['expense_count'] as int,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                s.labelNetHelp,
                style: glassText(
                  11,
                  family: 'Inter',
                  color: GlassScope.of(context).secondaryInk,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _labelTopBar(
  BuildContext context, {
  required String title,
  required VoidCallback onBack,
  required VoidCallback onAdd,
  required String addLabel,
}) {
  Widget circle(String glyph, String label, VoidCallback onTap) =>
      SizedBox.square(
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
  return SizedBox(
    height: 55,
    child: Row(
      children: [
        circle(
          'g7bd42deba',
          MaterialLocalizations.of(context).backButtonTooltip,
          onBack,
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: glassText(18, weight: FontWeight.w600, spacing: -0.55),
          ),
        ),
        circle('gfef0672f0', addLabel, onAdd),
      ],
    ),
  );
}

class _LabelSegment extends StatelessWidget {
  const _LabelSegment({
    required this.grid,
    required this.onGrid,
    required this.onList,
    required this.gridLabel,
    required this.listLabel,
  });
  final bool grid;
  final VoidCallback onGrid, onList;
  final String gridLabel, listLabel;

  Widget _slot(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final scope = GlassScope.of(context);
    final skin = scope.skin;
    return Expanded(
      child: Tooltip(
        message: label,
        child: GlassTap(
          label: label,
          selected: selected,
          onTap: onTap,
          child: Container(
            height: 38,
            alignment: Alignment.center,
            decoration: selected
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.alphaBlend(
                          Colors.white.withValues(alpha: 0.3),
                          skin.accent,
                        ),
                        skin.accent,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: skin.accent.withValues(alpha: 0.17),
                        blurRadius: 18,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  )
                : null,
            child: Text(
              label,
              style: glassText(
                13,
                weight: FontWeight.w500,
                color: selected
                    ? Colors.white
                    : scope.light
                    ? scope.mutedInk
                    : const Color(0xFFD0CBD2),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => GlassPanel(
    light: true,
    radius: 27,
    padding: const EdgeInsets.all(4),
    child: Row(
      children: [
        _slot(context, label: gridLabel, selected: grid, onTap: onGrid),
        const SizedBox(width: 2),
        _slot(context, label: listLabel, selected: !grid, onTap: onList),
      ],
    ),
  );
}

Widget _labelPart(BuildContext context, String title, {Widget? trailing}) =>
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
