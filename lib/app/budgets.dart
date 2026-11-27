import 'package:flutter/material.dart';

import '../core/database.dart';
import '../core/money.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';

class BudgetMetrics {
  final int limit, spent, days;
  BudgetMetrics(this.limit, this.spent, DateTime month, DateTime now)
    : days = DateTime.utc(month.year, month.month + 1)
          .difference(DateTime.utc(now.year, now.month, now.day))
          .inDays
          .clamp(0, DateTime(month.year, month.month + 1, 0).day);
  int get remaining => limit - spent;
  int get daily => days == 0 || remaining <= 0 ? 0 : remaining ~/ days;
  BigInt get percent =>
      (BigInt.from(spent) * BigInt.from(100)) ~/ BigInt.from(limit);
  int get status => percent >= BigInt.from(100)
      ? 2
      : percent >= BigInt.from(80)
      ? 1
      : 0;
}

class Budgets extends StatefulWidget {
  final Ledger db;
  final String Function(String) category;
  final String Function(int) money;
  const Budgets({
    super.key,
    required this.db,
    required this.category,
    required this.money,
  });
  @override
  State<Budgets> createState() => _BudgetsState();
}

class _BudgetsState extends State<Budgets> {
  DateTime month = DateTime.now();
  AppLocalizations get s => AppLocalizations.of(context);
  Future<void> edit([Map<String, dynamic>? r]) async {
    final cats = await widget.db.rows(
      "SELECT * FROM categories WHERE kind='expense' AND archived=0 ORDER BY name",
    );
    if (!mounted) return;
    int? category = r?['category'] ?? cats.firstOrNull?['id'];
    var recurring = r?['recurring'] == 1;
    var input = r == null
        ? ''
        : rupees(r['amount']).replaceAll(RegExp('[₹,]'), '');
    String? error;
    bool busy = false;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(s.budgets),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (r != null)
                  Text(widget.category(r['name']))
                else
                  DropdownButtonFormField<int>(
                    initialValue: category,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: s.category),
                    items: [
                      for (final c in cats)
                        DropdownMenuItem(
                          value: c['id'] as int,
                          child: Text(widget.category(c['name'])),
                        ),
                    ],
                    onChanged: (v) => category = v,
                  ),
                TextFormField(
                  initialValue: input,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: s.budgetLimit),
                  onChanged: (v) => input = v,
                ),
                SwitchListTile(
                  title: Text(s.repeatMonthly),
                  value: recurring,
                  onChanged: (v) => set(() => recurring = v),
                ),
                if (error != null) Text(error!),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (busy) return;
                      set(() => busy = true);
                      try {
                        await widget.db.setBudget(
                          category!,
                          month,
                          parsePaise(input),
                          recurring,
                        );
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (_) {
                        if (ctx.mounted) {
                          set(() {
                            error = s.failed;
                            busy = false;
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
    if (saved == true && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = Brand.colors(context);
    final monthLabel = MaterialLocalizations.of(context).formatMonthYear(month);
    return Scaffold(
      appBar: AppBar(title: Text(s.budgets)),
      floatingActionButton: FloatingActionButton(
        tooltip: s.addBudget,
        onPressed: edit,
        child: const Icon(Icons.add_rounded),
      ),
      body: FutureBuilder(
        future: widget.db.budgets(month),
        builder: (ctx, snap) {
          if (snap.hasError) {
            return FullScreenMessage(
              icon: Icons.error_outline_rounded,
              title: s.failed,
              message: s.failed,
              action: FilledButton(
                onPressed: () => setState(() {}),
                child: Text(s.retry),
              ),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final rows = snap.data!;
          final allocated = rows.fold<int>(
            0,
            (sum, r) => sum + (r['amount'] as int),
          );
          final spent = rows.fold<int>(
            0,
            (sum, r) => sum + (r['spent'] as int),
          );
          return ListView(
            padding: Brand.inset,
            children: [
              Panel(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: s.previous,
                      onPressed: () => setState(
                        () => month = DateTime(month.year, month.month - 1),
                      ),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            monthLabel,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${rows.length} ${s.budgets.toLowerCase()}',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11, color: c.muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: s.next,
                      onPressed: () => setState(
                        () => month = DateTime(month.year, month.month + 1),
                      ),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (rows.isNotEmpty) ...[
                Panel(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.allocated,
                        style: TextStyle(fontSize: 11.5, color: c.muted),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: MoneyText(
                          widget.money(allocated),
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.9,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(height: 1, color: c.border),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _summary(
                              context,
                              s.expense,
                              widget.money(spent),
                              c.expense,
                            ),
                          ),
                          Expanded(
                            child: _summary(
                              context,
                              s.remaining,
                              widget.money(allocated - spent),
                              allocated - spent < 0 ? c.expense : c.income,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SectionHeader(s.budgets),
                for (final r in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _budgetCard(context, r),
                  ),
              ] else
                Panel(
                  child: EmptyState(
                    icon: Icons.savings_outlined,
                    title: s.emptyBudgets,
                    message: s.budgetEmptyHelp,
                    action: FilledButton.icon(
                      onPressed: edit,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(s.addBudget),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _summary(
    BuildContext context,
    String label,
    String value,
    Color color,
  ) {
    final c = Brand.colors(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11, color: c.muted),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: MoneyText(
            value,
            maxLines: 1,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
      ],
    );
  }

  Widget _budgetCard(BuildContext context, Map<String, dynamic> r) {
    final c = Brand.colors(context);
    final m = BudgetMetrics(
      r['amount'] as int,
      r['spent'] as int,
      month,
      DateTime.now(),
    );
    final color = [c.income, c.warning, c.expense][m.status];
    final label = [s.normal, s.nearLimit, s.overBudget][m.status];
    return Panel(
      onTap: () => edit(r),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CategoryGlyph(r['name'] as String, size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.category(r['name'] as String),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(child: StatusPill(label, color: color)),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: m.percent.clampPercent,
              minHeight: 7,
              color: color,
              backgroundColor: c.border,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _summary(
                  context,
                  s.expense,
                  widget.money(m.spent),
                  c.muted,
                ),
              ),
              Expanded(
                child: _summary(
                  context,
                  s.budgetLimit,
                  widget.money(m.limit),
                  c.muted,
                ),
              ),
              Expanded(
                child: _summary(
                  context,
                  s.remaining,
                  widget.money(m.remaining),
                  m.remaining < 0 ? c.expense : c.income,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              Text(
                '${s.daysLeft} ${m.days}',
                style: TextStyle(fontSize: 11, color: c.muted),
              ),
              Text(
                '${s.dailyAllowance} ${widget.money(m.daily)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: c.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

extension on BigInt {
  double get clampPercent => toInt().clamp(0, 100) / 100;
}
