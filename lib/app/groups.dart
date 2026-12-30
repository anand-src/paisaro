import 'package:flutter/material.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import '../core/database.dart';
import '../core/money.dart';
import '../l10n/app_localizations.dart';
import 'overview.dart';
import 'design.dart';
import 'labels.dart';
import 'label_editor.dart' show editFinanceGroup, GroupGlyph;

class GroupsPage extends StatefulWidget {
  final Ledger db;
  final bool labels, hidden;
  final String Function(String) category;
  const GroupsPage({
    super.key,
    required this.db,
    required this.labels,
    required this.hidden,
    required this.category,
  });
  @override
  State<GroupsPage> createState() => _GroupsPageState();
}

class _GroupsPageState extends State<GroupsPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  late Future<List<Map<String, dynamic>>> records;
  @override
  void initState() {
    super.initState();
    records = load();
  }

  Future<List<Map<String, dynamic>>> load() => widget.db.rows(
    widget.labels
        ? 'SELECT * FROM labels ORDER BY name'
        : 'SELECT * FROM categories ORDER BY archived,kind,name',
  );
  String kind = 'expense';
  Future<void> edit([Map<String, dynamic>? row]) async {
    final id = await editFinanceGroup(
      context,
      widget.db,
      categoryKind: kind,
      row: row,
    );
    if (id != null && mounted) {
      setState(() {
        records = load();
      });
    }
  }

  Future<void> remove(Map<String, dynamic> row) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.delete),
        content: Text('${row['name']}\n\n${s.categoryArchiveHelp}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.delete),
          ),
        ],
      ),
    );
    if (yes != true) return;
    await widget.db.removeCategory(row['id']);
    if (mounted) {
      setState(() {
        records = load();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.labels) {
      return LabelsPage(
        db: widget.db,
        hidden: widget.hidden,
        category: widget.category,
      );
    }
    final skin = GlassScope.of(context).skin;
    Widget circle(String glyph, String label, VoidCallback? onTap) =>
        SizedBox.square(
          dimension: 48,
          child: Center(
            child: Tooltip(
              message: label,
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
                          s.categories,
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
                      circle('gfef0672f0', s.addCategory, edit),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: FutureBuilder(
                  future: records,
                  builder: (ctx, snap) {
                    if (snap.hasError) {
                      return Center(
                        child: FilledButton(
                          onPressed: () => setState(() {
                            records = load();
                          }),
                          child: Text(s.retry),
                        ),
                      );
                    }
                    if (!snap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final all = snap.data!;
                    final kinds = [
                      'expense',
                      'income',
                      if (all.any((r) => r['kind'] == 'transfer')) 'transfer',
                    ];
                    final rows = all.where((r) => r['kind'] == kind).toList();
                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                          child: _GroupsSegment(
                            kinds: kinds,
                            selected: kind,
                            label: (value) => value == 'expense'
                                ? s.expense
                                : value == 'income'
                                ? s.income
                                : s.transfer,
                            onChanged: (value) => setState(() => kind = value),
                          ),
                        ),
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  2,
                                  22,
                                  2,
                                  10,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${kind == 'expense'
                                            ? s.expense
                                            : kind == 'income'
                                            ? s.income
                                            : s.transfer} ${s.categories}',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: glassText(
                                          16,
                                          weight: FontWeight.w600,
                                          spacing: -0.45,
                                        ),
                                      ),
                                    ),
                                    GlassTap(
                                      label: s.edit,
                                      onTap: () => edit(),
                                      child: Text(
                                        s.edit,
                                        style: glassText(
                                          12.5,
                                          weight: FontWeight.w500,
                                          color: GlassScope.of(context).link,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (rows.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 32,
                                  ),
                                  child: EmptyState(
                                    icon: Icons.category_outlined,
                                    title: s.categories,
                                    message: s.labelInfoHelp,
                                  ),
                                )
                              else
                                GlassPanel(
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
                                        Dismissible(
                                          key: ValueKey(
                                            'category-${rows[i]['id']}',
                                          ),
                                          direction: rows[i]['is_default'] == 0
                                              ? DismissDirection.endToStart
                                              : DismissDirection.none,
                                          confirmDismiss: (_) async {
                                            await remove(rows[i]);
                                            return false;
                                          },
                                          background: Container(
                                            alignment: Alignment.centerRight,
                                            padding: const EdgeInsets.only(
                                              right: 8,
                                            ),
                                            child: Icon(
                                              Icons.delete_outline,
                                              color: GlassScope.of(context)
                                                  .secondaryInk,
                                            ),
                                          ),
                                          child: GlassTap(
                                            label: widget.category(
                                              rows[i]['name'] as String,
                                            ),
                                            onTap: () => edit(rows[i]),
                                            child: ConstrainedBox(
                                              constraints: const BoxConstraints(
                                                minHeight: 62,
                                              ),
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 7,
                                                    ),
                                                child: Row(
                                                  children: [
                                                    Container(
                                                      width: 37,
                                                      height: 37,
                                                      decoration: BoxDecoration(
                                                        color:
                                                            (rows[i]['tint'] ==
                                                                        null
                                                                    ? palette[rows[i]['color']]
                                                                    : Color(
                                                                        rows[i]['tint'],
                                                                      ))
                                                                .withValues(
                                                                  alpha: 0.09,
                                                                ),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              13,
                                                            ),
                                                        border: Border.all(
                                                          color: Colors.white
                                                              .withValues(
                                                                alpha: 0.047,
                                                              ),
                                                        ),
                                                      ),
                                                      child: Center(
                                                        child: GroupGlyph(
                                                          artwork:
                                                              rows[i]['artwork'],
                                                          icon:
                                                              rows[i]['symbol'] ==
                                                                  null
                                                              ? categoryIconFor(
                                                                  rows[i]['name'],
                                                                  rows[i]['icon'],
                                                                  Theme.of(
                                                                    ctx,
                                                                  ).colorScheme,
                                                                )
                                                              : labelIcons[(rows[i]['symbol']
                                                                        as int)
                                                                    .clamp(
                                                                      0,
                                                                      labelIcons
                                                                              .length -
                                                                          1,
                                                                    )],
                                                          size: 20,
                                                          color:
                                                              rows[i]['tint'] ==
                                                                  null
                                                              ? palette[rows[i]['color']]
                                                              : Color(
                                                                  rows[i]['tint'],
                                                                ),
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 12),
                                                    Expanded(
                                                      child: Text(
                                                        widget.category(
                                                          rows[i]['name']
                                                              as String,
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: glassText(
                                                          14,
                                                          weight:
                                                              FontWeight.w500,
                                                        ),
                                                      ),
                                                    ),
                                                    if (rows[i]['archived'] ==
                                                        1) ...[
                                                      Container(
                                                        height: 22,
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 8,
                                                            ),
                                                        decoration: BoxDecoration(
                                                          color: skin.accent
                                                              .withValues(
                                                                alpha: 0.18,
                                                              ),
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                50,
                                                              ),
                                                        ),
                                                        child: Center(
                                                          widthFactor: 1,
                                                          child: Text(
                                                            s.archived,
                                                            style: glassText(
                                                              10.5,
                                                              weight: FontWeight
                                                                  .w600,
                                                              color:
                                                                  GlassScope.of(
                                                                    context,
                                                                  ).link,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 6),
                                                    ],
                                                    GlassGlyph(
                                                      'g869254026',
                                                      size: 16,
                                                      color: Colors.white
                                                          .withValues(
                                                            alpha: 0.576,
                                                          ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LabelReport extends StatefulWidget {
  final Ledger db;
  final Map<String, dynamic> label;
  final bool hidden;
  const LabelReport({
    super.key,
    required this.db,
    required this.label,
    required this.hidden,
  });
  @override
  State<LabelReport> createState() => _LabelReportState();
}

class _LabelReportState extends State<LabelReport> {
  int period = 2, offset = 0, limit = 30;
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context), now = DateTime.now();
    final start = switch (period) {
      0 => DateTime(now.year, now.month, now.day + offset),
      1 => DateTime(
        now.year,
        now.month,
        now.day - now.weekday + 1 + 7 * offset,
      ),
      _ => DateTime(now.year, now.month + offset),
    };
    final end = period == 2
        ? DateTime(start.year, start.month + 1)
        : DateTime(start.year, start.month, start.day + (period == 1 ? 7 : 1));
    final id = widget.label['id'] as int;
    String money(int v) => widget.hidden ? '••••' : rupees(v);
    return Scaffold(
      appBar: AppBar(title: Text(widget.label['name'])),
      body: ListView(
        padding: Brand.inset,
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final (i, title) in [s.daily, s.weekly, s.monthly].indexed)
                ChoiceChip(
                  label: Text(title),
                  selected: period == i,
                  onSelected: (_) => setState(() {
                    period = i;
                    offset = 0;
                    limit = 30;
                  }),
                ),
            ],
          ),
          Row(
            children: [
              IconButton(
                tooltip: s.previous,
                onPressed: () => setState(() {
                  offset--;
                  limit = 30;
                }),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  MaterialLocalizations.of(context).formatMediumDate(start),
                ),
              ),
              IconButton(
                tooltip: s.next,
                onPressed: () => setState(() {
                  offset++;
                  limit = 30;
                }),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          FutureBuilder(
            future: widget.db.labelTotals(id, start, end),
            builder: (ctx, snap) {
              if (snap.hasError) return Text(s.failed);
              if (!snap.hasData) return const LinearProgressIndicator();
              final r = snap.data!;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MoneyText('${s.income}  ${money(r['income'])}'),
                      MoneyText('${s.expense}  ${money(r['expense'])}'),
                      MoneyText(
                        '${s.netCash}  ${money(r['income'] - r['expense'])}',
                      ),
                      Text('${s.transactions}  ${r['n']}'),
                    ],
                  ),
                ),
              );
            },
          ),
          FutureBuilder(
            future: widget.db.history(
              label: id,
              start: start,
              end: end,
              limit: limit,
            ),
            builder: (ctx, snap) {
              if (snap.hasError) return Text(s.failed);
              final rows = snap.data;
              if (rows == null) return const LinearProgressIndicator();
              return Column(
                children: [
                  for (final r in rows)
                    ListTile(
                      title: Text(r['account']),
                      subtitle: Text(r['note']),
                      trailing: MoneyText(money(r['amount'])),
                    ),
                  if (rows.length == limit)
                    TextButton(
                      onPressed: () => setState(() => limit += 30),
                      child: Text(s.loadMore),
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

class _GroupsSegment extends StatelessWidget {
  const _GroupsSegment({
    required this.kinds,
    required this.selected,
    required this.label,
    required this.onChanged,
  });
  final List<String> kinds;
  final String selected;
  final String Function(String) label;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final skin = GlassScope.of(context).skin;
    return GlassPanel(
      light: true,
      radius: 27,
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          for (var i = 0; i < kinds.length; i++) ...[
            if (i > 0) const SizedBox(width: 2),
            Expanded(
              child: GlassTap(
                label: label(kinds[i]),
                selected: selected == kinds[i],
                onTap: () => onChanged(kinds[i]),
                child: Container(
                  height: 38,
                  alignment: Alignment.center,
                  decoration: selected == kinds[i]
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
                    label(kinds[i]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: glassText(
                      13,
                      weight: FontWeight.w500,
                      color: selected == kinds[i]
                          ? Colors.white
                          : GlassScope.of(context).light
                          ? GlassScope.of(context).mutedInk
                          : const Color(0xFFD0CBD2),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
