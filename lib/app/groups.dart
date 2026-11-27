import 'package:flutter/material.dart';

import '../core/database.dart';
import '../core/money.dart';
import '../l10n/app_localizations.dart';
import 'overview.dart';
import 'design.dart';
import 'labels.dart';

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
  Future<void> edit([Map<String, dynamic>? row]) async {
    var name = row?['name'] as String? ?? '',
        kind = row?['kind'] as String? ?? 'expense',
        color = row?['color'] as int? ?? 0,
        icon = row?['icon'] as int? ?? 0,
        archived = row?['archived'] == 1,
        busy = false;
    String? error;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(widget.labels ? s.labels : s.category),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: name,
                  decoration: InputDecoration(labelText: s.groupName),
                  onChanged: (v) => name = v,
                ),
                if (!widget.labels) ...[
                  DropdownButtonFormField<String>(
                    initialValue: kind,
                    items: [
                      DropdownMenuItem(
                        value: 'expense',
                        child: Text(s.expense),
                      ),
                      DropdownMenuItem(value: 'income', child: Text(s.income)),
                    ],
                    onChanged: row == null ? (v) => set(() => kind = v!) : null,
                  ),
                  Wrap(
                    children: [
                      for (var i = 0; i < symbols.length; i++)
                        IconButton(
                          tooltip: [
                            s.category,
                            s.category0,
                            s.category2,
                            s.category1,
                            s.category4,
                          ][i],
                          isSelected: icon == i,
                          icon: Icon(symbols[i]),
                          onPressed: () => set(() => icon = i),
                        ),
                    ],
                  ),
                  if (row != null)
                    SwitchListTile(
                      title: Text(s.archived),
                      value: archived,
                      onChanged: (v) => set(() => archived = v),
                    ),
                ],
                Wrap(
                  children: [
                    for (var i = 0; i < palette.length; i++)
                      IconButton(
                        tooltip: [
                          s.emerald,
                          s.blue,
                          s.berry,
                          s.ochre,
                          s.violet,
                        ][i],
                        icon: Icon(
                          color == i ? Icons.check_circle : Icons.circle,
                          color: palette[i],
                        ),
                        onPressed: () => set(() => color = i),
                      ),
                  ],
                ),
                if (error != null) Text(error!),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(ctx),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (busy) return;
                      set(() => busy = true);
                      try {
                        await widget.db.saveGroup(
                          label: widget.labels,
                          name: name,
                          kind: kind,
                          id: row?['id'],
                          color: color,
                          icon: icon,
                          archived: archived,
                        );
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (_) {
                        if (ctx.mounted) {
                          set(() {
                            busy = false;
                            error = s.failed;
                          });
                        }
                      }
                    },
              child: Text(s.save),
            ),
          ],
        ),
      ),
    );
    if (saved == true && mounted) {
      setState(() {
        records = load();
      });
    }
  }

  @override
  Widget build(BuildContext context) => widget.labels
      ? LabelsPage(
          db: widget.db,
          hidden: widget.hidden,
          category: widget.category,
        )
      : Scaffold(
          appBar: AppBar(title: Text(widget.labels ? s.labels : s.categories)),
          floatingActionButton: FloatingActionButton(
            tooltip: widget.labels ? s.addLabel : s.addCategory,
            onPressed: edit,
            child: const Icon(Icons.add),
          ),
          body: FutureBuilder(
            future: records,
            builder: (ctx, snap) {
              if (snap.hasError) return Center(child: Text(s.failed));
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final data = snap.data!;
              if (data.isEmpty) {
                return Center(
                  child: EmptyState(
                    icon: Icons.label_outline_rounded,
                    title: widget.labels ? s.labels : s.categories,
                    action: FilledButton.icon(
                      onPressed: edit,
                      icon: const Icon(Icons.add_rounded),
                      label: Text(widget.labels ? s.addLabel : s.addCategory),
                    ),
                  ),
                );
              }
              return ListView.separated(
                padding: Brand.inset,
                itemCount: data.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, indent: 56),
                itemBuilder: (ctx, i) {
                  final r = data[i];
                  return ListTile(
                    leading: Icon(
                      widget.labels
                          ? Icons.label_outline
                          : categoryIconFor(
                              r['name'],
                              r['icon'],
                              Theme.of(context).colorScheme,
                            ),
                      color: Brand.isDark(context)
                          ? Color.lerp(palette[r['color']], Colors.white, .55)
                          : palette[r['color']],
                    ),
                    title: Text(
                      widget.labels ? r['name'] : widget.category(r['name']),
                    ),
                    subtitle: widget.labels
                        ? null
                        : Text(
                            r['archived'] == 1
                                ? s.archived
                                : r['kind'] == 'expense'
                                ? s.expense
                                : s.income,
                          ),
                    onTap: () => widget.labels
                        ? Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => LabelReport(
                                db: widget.db,
                                label: r,
                                hidden: widget.hidden,
                              ),
                            ),
                          )
                        : edit(r),
                    trailing: IconButton(
                      tooltip: s.edit,
                      onPressed: () => edit(r),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  );
                },
              );
            },
          ),
        );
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
