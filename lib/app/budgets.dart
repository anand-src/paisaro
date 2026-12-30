import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import '../core/database.dart';
import '../core/money.dart';
import '../l10n/app_localizations.dart';
import 'account_widgets.dart';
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
  final void Function(int categoryId)? onAddExpense;
  const Budgets({
    super.key,
    required this.db,
    required this.category,
    required this.money,
    this.onAddExpense,
  });
  @override
  State<Budgets> createState() => _BudgetsState();
}

class _BudgetsState extends State<Budgets> {
  DateTime month = DateTime.now();
  late Future<List<Map<String, dynamic>>> budgetRows;
  AppLocalizations get s => AppLocalizations.of(context);
  @override
  void initState() {
    super.initState();
    budgetRows = widget.db.budgets(month);
  }

  void _reload() {
    setState(() {
      budgetRows = widget.db.budgets(month);
    });
  }

  void _shiftMonth(int delta) {
    setState(() {
      month = DateTime(month.year, month.month + delta);
      budgetRows = widget.db.budgets(month);
    });
  }

  Future<void> _edit([Map<String, dynamic>? row]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => BudgetEditorPage(
          db: widget.db,
          row: row,
          month: month,
          categoryName: widget.category,
          money: widget.money,
        ),
      ),
    );
    if (saved == true && mounted) _reload();
  }

  Future<void> _details(Map<String, dynamic> row) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => BudgetDetailsPage(
          db: widget.db,
          row: row,
          month: month,
          categoryName: widget.category,
          money: widget.money,
          onAddExpense: widget.onAddExpense,
        ),
      ),
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final monthLabel = MaterialLocalizations.of(context).formatMonthYear(month);
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: s.budgets,
              onBack: () => Navigator.maybePop(context),
              actionGlyph: 'gfef0672f0',
              actionLabel: s.addBudget,
              onAction: () => _edit(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 10, 21, 6),
            child: _PeriodRow(
              label: monthLabel,
              onPrevious: () => _shiftMonth(-1),
              onNext: () => _shiftMonth(1),
            ),
          ),
          Expanded(
            child: FutureBuilder(
              future: budgetRows,
              builder: (ctx, snap) {
                if (snap.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(s.failed),
                        TextButton(onPressed: _reload, child: Text(s.retry)),
                      ],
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
                final percent = allocated == 0
                    ? 0.0
                    : (spent / allocated).clamp(0.0, 1.0);
                return ListView(
                  padding: const EdgeInsets.fromLTRB(21, 8, 21, 20),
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
                                  'Left to spend',
                                  style: accountMuted(context, 13),
                                ),
                                const SizedBox(height: 5),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    widget.money(allocated - spent),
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
                                  '${widget.money(spent)} of ${widget.money(allocated)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: accountMuted(context, 12.5),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          _BudgetRing(
                            percent: percent,
                            value: '${(percent * 100).round()}%',
                            caption: 'used',
                            size: 104,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    AccountSectionTitle(
                      'Category budgets',
                      action: '${rows.length} active',
                    ),
                    if (rows.isEmpty)
                      GlassPanel(
                        light: true,
                        radius: 23,
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            GlassGlyph(
                              'g60349fae8',
                              size: 36,
                              color: accountLink(context),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              s.emptyBudgets,
                              textAlign: TextAlign.center,
                              style: accountText(16, weight: FontWeight.w600),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              s.budgetEmptyHelp,
                              textAlign: TextAlign.center,
                              style: accountMuted(context, 13),
                            ),
                            const SizedBox(height: 14),
                            GlassAction(
                              text: s.addBudget,
                              leading: const GlassGlyph('gfef0672f0', size: 18),
                              onPressed: () => _edit(),
                            ),
                          ],
                        ),
                      )
                    else
                      AccountGroup(
                        children: [
                          for (final r in rows)
                            _BudgetCell(
                              row: r,
                              categoryName: widget.category(
                                r['name'] as String,
                              ),
                              money: widget.money,
                              onTap: () => _details(r),
                            ),
                        ],
                      ),
                  ],
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 6, 21, 12),
            child: GlassAction(
              text: s.addBudget,
              leading: const GlassGlyph('gfef0672f0', size: 20),
              onPressed: () => _edit(),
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
  final VoidCallback onPrevious, onNext;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 34,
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
          child: AccountTopBar.circle(
            glyph: 'g7bd42deba',
            label: MaterialLocalizations.of(context).nextMonthTooltip,
            size: 32,
            onTap: onNext,
          ),
        ),
      ],
    ),
  );
}

class _BudgetRing extends StatelessWidget {
  const _BudgetRing({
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
      painter: _RingPainter(
        percent: percent,
        accent: accountSkin(context).accent,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            maxLines: 1,
            style: accountText(
              size * .25,
              weight: FontWeight.w600,
              spacing: -.6,
            ),
          ),
          Text(caption, maxLines: 1, style: accountMuted(context, size * .115)),
        ],
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.percent, required this.accent});
  final double percent;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final stroke = size.width * .085;
    final center = rect.center;
    final radius = (size.width - stroke) / 2;
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: .09);
    canvas.drawCircle(center, radius, base);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: math.pi * 1.5,
        colors: [
          Color.lerp(accent, Colors.white, .35)!,
          accent,
          Color.lerp(accent, Colors.white, .2)!,
        ],
      ).createShader(rect);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * percent.clamp(0.0, 1.0),
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.percent != percent || old.accent != accent;
}

class _BudgetCell extends StatelessWidget {
  const _BudgetCell({
    required this.row,
    required this.categoryName,
    required this.money,
    required this.onTap,
  });
  final Map<String, dynamic> row;
  final String categoryName;
  final String Function(int) money;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final amount = row['amount'] as int;
    final spent = row['spent'] as int;
    final fraction = amount == 0 ? 0.0 : (spent / amount).clamp(0.0, 1.0);
    final tint = row['tint'] is int
        ? Color(row['tint'] as int)
        : Brand.categoryPalette[(row['color'] as int? ?? 0) % 5];
    return Column(
      children: [
        AccountCell(
          title: categoryName,
          leadingWidget: CategoryGlyph(
            row['name'] as String,
            size: 37,
            artwork: row['artwork'] as String?,
            symbol: row['symbol'] as int?,
            tintOverride: row['tint'] is int ? Color(row['tint'] as int) : null,
            iconOverride: categoryIconFor(
              row['name'] as String,
              row['icon'] as int? ?? 0,
              Theme.of(context).colorScheme,
            ),
          ),
          trailing: Text(
            '${money(spent)} / ${money(amount)}',
            maxLines: 1,
            style: accountText(12.5, weight: FontWeight.w600, spacing: -.3),
          ),
          onTap: onTap,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(49, 0, 0, 10),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: .09),
              color: fraction >= 1 ? GlassScope.of(context).negative : tint,
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 076 Budget details
// ---------------------------------------------------------------------------

class BudgetDetailsPage extends StatefulWidget {
  const BudgetDetailsPage({
    super.key,
    required this.db,
    required this.row,
    required this.month,
    required this.categoryName,
    required this.money,
    this.onAddExpense,
  });
  final Ledger db;
  final Map<String, dynamic> row;
  final DateTime month;
  final String Function(String) categoryName;
  final String Function(int) money;
  final void Function(int categoryId)? onAddExpense;

  @override
  State<BudgetDetailsPage> createState() => _BudgetDetailsPageState();
}

class _BudgetDetailsPageState extends State<BudgetDetailsPage> {
  late Map<String, dynamic> row;
  late DateTime month;
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> entries = [];

  int get categoryId => row['category'] as int;
  int get limit => row['amount'] as int;
  int get spent => row['spent'] as int;

  @override
  void initState() {
    super.initState();
    row = Map<String, dynamic>.from(widget.row);
    month = widget.month;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final start = DateTime(month.year, month.month);
      final end = DateTime(month.year, month.month + 1);
      final history = await widget.db.history(
        account: null,
        category: categoryId,
        start: start,
        end: end,
        limit: 5,
      );
      final rows = await widget.db.budgets(month);
      final current = rows
          .where((r) => r['category'] == categoryId)
          .firstOrNull;
      if (!mounted) return;
      setState(() {
        if (current != null) row = current;
        entries = history;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = AppLocalizations.of(context).failed;
      });
    }
  }

  Future<void> _edit() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => BudgetEditorPage(
          db: widget.db,
          row: row,
          month: month,
          categoryName: widget.categoryName,
          money: widget.money,
        ),
      ),
    );
    if (saved == true && mounted) {
      await _load();
    }
  }

  void _shiftMonth(int delta) {
    setState(() => month = DateTime(month.year, month.month + delta));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final m = BudgetMetrics(limit, spent, month, DateTime.now());
    final percent = limit == 0 ? 0.0 : (spent / limit).clamp(0.0, 1.0);
    final status = m.status;
    final flag = [s.normal, s.nearLimit, s.overBudget][status];
    final flagColor = [
      GlassScope.of(context).positive,
      GlassScope.of(context).readableTint(const Color(0xFFF7C47C)),
      GlassScope.of(context).negative,
    ][status];
    final monthLabel = MaterialLocalizations.of(context).formatMonthYear(month);
    final category = widget.categoryName(row['name'] as String);
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: '$category budget',
              onBack: () => Navigator.maybePop(context),
              actionGlyph: 'ge34180ca8',
              actionLabel: s.edit,
              onAction: _edit,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 10, 21, 6),
            child: _PeriodRow(
              label: monthLabel,
              onPrevious: () => _shiftMonth(-1),
              onNext: () => _shiftMonth(1),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 8, 21, 20),
              children: [
                GlassPanel(
                  light: true,
                  radius: 23,
                  padding: const EdgeInsets.fromLTRB(18, 17, 18, 14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Available',
                                  style: accountMuted(context, 13),
                                ),
                                const SizedBox(height: 5),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    widget.money(limit - spent),
                                    maxLines: 1,
                                    style: accountText(
                                      34,
                                      weight: FontWeight.w600,
                                      spacing: -1.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: flagColor.withValues(alpha: .14),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    flag,
                                    style: accountText(11.5, color: flagColor),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          _BudgetRing(
                            percent: percent,
                            value: '${(percent * 100).round()}%',
                            caption: 'spent',
                            size: 104,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Divider(
                        height: 1,
                        color: Colors.white.withValues(alpha: .1),
                      ),
                      const SizedBox(height: 11),
                      Row(
                        children: [
                          Expanded(
                            child: _metric(
                              context,
                              'Budget',
                              widget.money(limit),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 42,
                            color: Colors.white.withValues(alpha: .1),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _metric(
                              context,
                              'Spent',
                              widget.money(spent),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                GlassPanel(
                  light: true,
                  radius: 23,
                  padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: const Color(0xFF8DBEFF).withValues(alpha: .1),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Center(
                          child: GlassGlyph(
                            'g6268583ae',
                            size: 20,
                            color: Color(0xFF8DBEFF),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${m.days} ${s.daysLeft}',
                              style: accountText(14, weight: FontWeight.w600),
                            ),
                            Text(
                              '${widget.money(m.daily)} ${s.dailyAllowance}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: accountMuted(context, 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                AccountSectionTitle(
                  '$category ${s.expenses}',
                  action: s.viewAll,
                  onAction: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BudgetTransactionsPage(
                        db: widget.db,
                        month: month,
                        category: categoryId,
                        categoryName: widget.categoryName,
                        money: widget.money,
                      ),
                    ),
                  ),
                ),
                if (loading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (error != null)
                  Text(error!, style: accountMuted(context, 13))
                else if (entries.isEmpty)
                  GlassPanel(
                    light: true,
                    radius: 23,
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      s.noTransactionsInPeriod,
                      textAlign: TextAlign.center,
                      style: accountMuted(context, 13),
                    ),
                  )
                else
                  AccountGroup(
                    children: [
                      for (final e in entries)
                        AccountCell(
                          title: widget.categoryName(
                            e['title'] as String? ?? s.expense,
                          ),
                          subtitle:
                              '${e['account'] ?? ''} · ${TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch(e['stamp'] as int)).format(context)}',
                          leadingWidget: CategoryGlyph(
                            e['title'] as String? ?? s.expense,
                            size: 37,
                            tintOverride: e['category_tint'] is int
                                ? Color(e['category_tint'] as int)
                                : null,
                          ),
                          trailing: Text(
                            '−${widget.money(e['amount'] as int? ?? 0)}',
                            style: accountText(
                              14,
                              weight: FontWeight.w600,
                              color: const Color(0xFFFF9EAA),
                            ),
                          ),
                          onTap: null,
                        ),
                    ],
                  ),
                if (row['recurring'] == 1) ...[
                  const SizedBox(height: 12),
                  Text(s.repeatMonthly, style: accountMuted(context, 12)),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 6, 21, 12),
            child: GlassAction(
              text: '${s.addTransaction} · ${s.expense}',
              leading: const GlassGlyph('gfef0672f0', size: 20),
              onPressed: widget.onAddExpense == null
                  ? null
                  : () => widget.onAddExpense!(categoryId),
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(BuildContext context, String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: accountMuted(context, 12)),
      const SizedBox(height: 5),
      Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: accountText(18, weight: FontWeight.w600, spacing: -.3),
      ),
    ],
  );
}

class BudgetTransactionsPage extends StatefulWidget {
  const BudgetTransactionsPage({
    super.key,
    required this.db,
    required this.month,
    required this.category,
    required this.categoryName,
    required this.money,
  });
  final Ledger db;
  final DateTime month;
  final int category;
  final String Function(String) categoryName;
  final String Function(int) money;

  @override
  State<BudgetTransactionsPage> createState() => _BudgetTransactionsPageState();
}

class _BudgetTransactionsPageState extends State<BudgetTransactionsPage> {
  late Future<List<Map<String, dynamic>>> rows;

  @override
  void initState() {
    super.initState();
    rows = widget.db.history(
      category: widget.category,
      start: DateTime(widget.month.year, widget.month.month),
      end: DateTime(widget.month.year, widget.month.month + 1),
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
              title: s.transactions,
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: FutureBuilder(
              future: rows,
              builder: (ctx, snap) {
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
                            title: widget.categoryName(
                              e['title'] as String? ?? s.expense,
                            ),
                            subtitle:
                                '${e['account'] ?? ''} · ${MaterialLocalizations.of(context).formatMediumDate(DateTime.fromMillisecondsSinceEpoch(e['stamp'] as int))}',
                            leadingWidget: CategoryGlyph(
                              e['title'] as String? ?? s.expense,
                              size: 37,
                            ),
                            trailing: Text(
                              widget.money(e['amount'] as int? ?? 0),
                              style: accountText(14, weight: FontWeight.w600),
                            ),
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
// 077 New / edit budget
// ---------------------------------------------------------------------------

class BudgetEditorPage extends StatefulWidget {
  const BudgetEditorPage({
    super.key,
    required this.db,
    required this.month,
    required this.categoryName,
    required this.money,
    this.row,
  });
  final Ledger db;
  final Map<String, dynamic>? row;
  final DateTime month;
  final String Function(String) categoryName;
  final String Function(int) money;

  @override
  State<BudgetEditorPage> createState() => _BudgetEditorPageState();
}

class _BudgetEditorPageState extends State<BudgetEditorPage> {
  final amount = TextEditingController();
  List<Map<String, dynamic>> categories = [];
  int? category;
  late DateTime start;
  bool recurring = false;
  bool busy = false;
  String? error;
  AppLocalizations get s => AppLocalizations.of(context);

  @override
  void initState() {
    super.initState();
    final row = widget.row;
    amount.text = row == null
        ? ''
        : rupees(row['amount'] as int).replaceAll(RegExp('[₹,]'), '');
    recurring = row?['recurring'] == 1;
    final key = row?['month'] as int?;
    start = key == null
        ? widget.month
        : DateTime((key - 1) ~/ 12, (key - 1) % 12 + 1);
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final rows = await widget.db.query(
      "SELECT * FROM categories WHERE kind='expense' AND (archived=0 OR id=?) ORDER BY name",
      [widget.row?['category']],
    );
    if (!mounted) return;
    setState(() {
      categories = rows;
      category =
          widget.row?['category'] as int? ?? rows.firstOrNull?['id'] as int?;
    });
  }

  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  Future<void> _pickCategory() async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => GlassScope(
        skin: accountSkin(context),
        brightness: Theme.of(ctx).brightness,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: SafeArea(
            top: false,
            child: GlassPanel(
              light: true,
              radius: 23,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final c in categories)
                    AccountCell(
                      title: widget.categoryName(c['name'] as String),
                      leadingWidget: CategoryGlyph(
                        c['name'] as String,
                        size: 33,
                        iconOverride: categoryIconFor(
                          c['name'] as String,
                          c['icon'] as int? ?? 0,
                          Theme.of(context).colorScheme,
                        ),
                      ),
                      trailing: c['id'] == category
                          ? GlassGlyph(
                              'g832266c79',
                              size: 16,
                              color: accountLink(context),
                            )
                          : null,
                      onTap: () => Navigator.pop(ctx, c['id'] as int),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (picked != null) setState(() => category = picked);
  }

  Future<void> _pickMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: start,
      firstDate: DateTime(start.year - 100),
      lastDate: DateTime(start.year + 100),
    );
    if (picked != null) {
      setState(() => start = DateTime(picked.year, picked.month));
    }
  }

  Future<void> _save() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (category == null) throw const FormatException();
      final value = parsePaise(amount.text);
      if (value <= 0) throw const FormatException();
      await widget.db.saveBudget(
        id: widget.row?['id'] as int?,
        category: category!,
        start: start,
        amount: value,
        recurring: recurring,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = s.failed;
      });
    }
  }

  Future<void> _delete() async {
    final row = widget.row;
    if (row == null || busy) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.delete),
        content: Text(widget.categoryName(row['name'] as String)),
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
    if (yes != true || !mounted) return;
    setState(() => busy = true);
    try {
      await widget.db.deleteBudget(row['id'] as int);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = s.failed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final chosen = categories.where((c) => c['id'] == category).firstOrNull;
    final monthLabel = MaterialLocalizations.of(context).formatMonthYear(start);
    var parsed = 0;
    try {
      parsed = parsePaise(amount.text);
    } on FormatException {
      parsed = 0;
    }
    final alert = parsed * 80 ~/ 100;
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: widget.row == null ? 'New budget' : 'Edit budget',
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 10, 21, 24),
              children: [
                Center(
                  child: Text(
                    'Monthly limit',
                    style: accountMuted(context, 14),
                  ),
                ),
                const SizedBox(height: 2),
                Center(
                  child: SizedBox(
                    width: 300,
                    child: TextField(
                      controller: amount,
                      enabled: !busy,
                      textAlign: TextAlign.center,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(() => error = null),
                      style: accountText(
                        46,
                        weight: FontWeight.w600,
                        spacing: -2,
                      ),
                      decoration: InputDecoration(
                        prefixText: '₹ ',
                        prefixStyle: accountText(
                          30,
                          family: 'Inter',
                          color: accountMutedColor(context),
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                AccountGroup(
                  children: [
                    AccountCell(
                      title: chosen == null
                          ? s.category
                          : widget.categoryName(chosen['name'] as String),
                      subtitle: 'Expense category',
                      leadingWidget: chosen == null
                          ? Container(
                              width: 37,
                              height: 37,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: .06),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: const Center(
                                child: Icon(Icons.category_outlined, size: 20),
                              ),
                            )
                          : CategoryGlyph(
                              chosen['name'] as String,
                              size: 37,
                              iconOverride: categoryIconFor(
                                chosen['name'] as String,
                                chosen['icon'] as int? ?? 0,
                                Theme.of(context).colorScheme,
                              ),
                            ),
                      onTap: busy ? null : _pickCategory,
                    ),
                    AccountCell(
                      title: 'Month',
                      glyph: 'g6268583ae',
                      tint: const Color(0xFF8DBEFF),
                      value: monthLabel,
                      onTap: busy ? null : _pickMonth,
                    ),
                    AccountCell(
                      title: s.repeatMonthly,
                      glyph: 'ga7a8efb3d',
                      tint: const Color(0xFF80CEC4),
                      trailing: Switch(
                        value: recurring,
                        onChanged: busy
                            ? null
                            : (value) => setState(() => recurring = value),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                AccountSectionTitle('Spending alert'),
                GlassPanel(
                  light: true,
                  radius: 23,
                  padding: const EdgeInsets.fromLTRB(16, 15, 16, 13),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Notify at 80%',
                              style: accountText(14, weight: FontWeight.w600),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: accountSkin(context).accent
                                  .withValues(alpha: .18),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              widget.money(alert),
                              style: accountText(
                                11.5,
                                color: accountLink(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: .8,
                          minHeight: 6,
                          backgroundColor: Colors.white.withValues(alpha: .09),
                          color: accountSkin(context).accent,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Text('50%', style: accountMuted(context, 11.5)),
                          const Spacer(),
                          Text('100%', style: accountMuted(context, 11.5)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'When recorded spending reaches the threshold, Paisaro shows a budget alert.',
                  style: accountMuted(context, 13),
                ),
                if (widget.row != null) ...[
                  const SizedBox(height: 14),
                  TextButton.icon(
                    onPressed: busy ? null : _delete,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    label: Text(
                      s.delete,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ],
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    error!,
                    style: accountText(
                      12.5,
                      family: 'Inter',
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 6, 21, 12),
            child: GlassAction(
              text: 'Save budget',
              leading: const GlassGlyph('g34fcf2b4f', size: 20),
              busy: busy,
              onPressed: _save,
            ),
          ),
        ],
      ),
    );
  }
}
