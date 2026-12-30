import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import '../core/finance_insights.dart';
import '../l10n/app_localizations.dart';
import 'account_widgets.dart';
import 'balance_chart.dart';
import 'design.dart';

/// Fallback account colours kept for the group/category editors, which store a
/// palette index rather than a colour.
const palette = Brand.categoryPalette;

const symbols = categorySymbols;

/// Month-by-month expense breakdown: a single donut, a real legend, and a
/// month switcher. Values come from the ledger; nothing is estimated.
class SpendingOverview extends StatefulWidget {
  final DateTime month;
  final List<Map<String, dynamic>> rows;
  final bool hidden;
  final String Function(int) money;
  final String Function(String) category;
  final ValueChanged<int> shift;
  final ValueChanged<int> open;
  const SpendingOverview({
    super.key,
    required this.month,
    required this.rows,
    required this.hidden,
    required this.money,
    required this.category,
    required this.shift,
    required this.open,
  });

  @override
  State<SpendingOverview> createState() => _SpendingOverviewState();
}

class _SpendingOverviewState extends State<SpendingOverview> {
  int touched = -1;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final c = Brand.colors(context);
    final rows = widget.rows;
    final total = rows.fold<int>(0, (n, r) => n + (r['spent'] as int));
    final monthLabel = MaterialLocalizations.of(context)
        .formatMonthYear(widget.month);
    final now = DateTime.now();
    final current =
        widget.month.year == now.year && widget.month.month == now.month;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.spendingOverview,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 1),
                  Text(
                    monthLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: c.muted),
                  ),
                ],
              ),
            ),
            _monthButton(
              Icons.chevron_left_rounded,
              s.previousMonth,
              () => widget.shift(-1),
            ),
            _monthButton(
              Icons.chevron_right_rounded,
              s.nextMonth,
              current ? null : () => widget.shift(1),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Panel(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: rows.isEmpty
              ? EmptyState(
                  icon: Icons.pie_chart_outline_rounded,
                  title: s.noSpendingYet,
                  message: s.addAnExpenseToSeeTheBreakdown,
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final wide =
                        constraints.maxWidth >= 400 &&
                        MediaQuery.textScalerOf(context).scale(14) <= 16;
                    final donut = _donut(
                      context,
                      rows,
                      total,
                      wide ? 158 : 148,
                    );
                    final legend = _legend(context, rows, total);
                    if (!wide) {
                      return Column(
                        children: [donut, const SizedBox(height: 14), legend],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        donut,
                        const SizedBox(width: 16),
                        Expanded(child: legend),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _monthButton(IconData icon, String tooltip, VoidCallback? onTap) =>
      IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, size: 20),
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          disabledForegroundColor: Brand.colors(context).muted
              .withValues(alpha: 0.35),
        ),
      );

  Widget _donut(
    BuildContext context,
    List<Map<String, dynamic>> rows,
    int total,
    double size,
  ) {
    final s = AppLocalizations.of(context);
    final c = Brand.colors(context);
    final selected = touched >= 0 && touched < rows.length ? touched : -1;
    final shownTotal = selected >= 0 ? rows[selected]['spent'] as int : total;
    final shownLabel = selected >= 0
        ? widget.category(rows[selected]['name'] as String)
        : s.totalSpent;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            PieChartData(
              sectionsSpace: 3,
              centerSpaceRadius: size * 0.3,
              startDegreeOffset: -90,
              pieTouchData: PieTouchData(
                enabled: true,
                touchCallback: (event, response) {
                  if (!event.isInterestedForInteractions ||
                      response == null ||
                      response.touchedSection == null) {
                    if (touched != -1) setState(() => touched = -1);
                    return;
                  }
                  final index = response.touchedSection!.touchedSectionIndex;
                  if (index != touched && index >= 0 && index < rows.length) {
                    setState(() => touched = index);
                  }
                },
              ),
              sections: [
                for (var i = 0; i < rows.length; i++)
                  PieChartSectionData(
                    value: (rows[i]['spent'] as int).toDouble(),
                    color: palette[(rows[i]['color'] as int) % palette.length],
                    radius: selected == i ? size * 0.22 : size * 0.18,
                    showTitle: false,
                  ),
              ],
            ),
            duration: Brand.motion(context, Brand.slow),
            curve: Curves.easeOutCubic,
          ),
          IgnorePointer(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: size * 0.62,
                  child: Text(
                    shownLabel,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                      color: c.muted,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                SizedBox(
                  width: size * 0.66,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: MoneyText(
                      widget.hidden ? '••••' : widget.money(shownTotal),
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _legend(
    BuildContext context,
    List<Map<String, dynamic>> rows,
    int total,
  ) {
    final c = Brand.colors(context);
    final top = rows.take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < top.length; i++)
          Semantics(
            button: true,
            label:
                '${widget.category(top[i]['name'] as String)}, ${widget.hidden ? 'amount hidden' : widget.money(top[i]['spent'] as int)}',
            child: InkWell(
              borderRadius: BorderRadius.circular(Brand.radiusSm),
              onTap: () => widget.open(top[i]['id'] as int),
              onTapDown: (_) => setState(() => touched = i),
              onTapCancel: () => setState(() => touched = -1),
              onTapUp: (_) => setState(() => touched = -1),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color:
                            palette[(top[i]['color'] as int) % palette.length],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.category(top[i]['name'] as String),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      total == 0
                          ? '0%'
                          : '${((top[i]['spent'] as int) / total * 100).round()}%',
                      style: TextStyle(fontSize: 12, color: c.muted),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: MoneyText(
                        widget.hidden
                            ? '••••'
                            : widget.money(top[i]['spent'] as int),
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (rows.length > top.length)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '+${rows.length - top.length} ${AppLocalizations.of(context).categories}',
                style: TextStyle(fontSize: 12, color: c.muted),
              ),
            ),
          ),
      ],
    );
  }
}

/// Balance overview (state 003): the live total, account balances and the
/// existing balance history, without duplicating ledger calculations.
class BalanceOverviewPage extends StatefulWidget {
  const BalanceOverviewPage({
    super.key,
    required this.accounts,
    required this.total,
    required this.hidden,
    required this.money,
    required this.points,
    this.income = 0,
    this.expense = 0,
    this.selectedAccountId,
    this.onSelectAccount,
    this.onToggleHidden,
  });
  final List<Map<String, dynamic>> accounts;
  final int total, income, expense;
  final bool hidden;
  final String Function(int) money;
  final List<BalancePoint> points;
  final int? selectedAccountId;
  final ValueChanged<int>? onSelectAccount;
  final ValueChanged<bool>? onToggleHidden;

  @override
  State<BalanceOverviewPage> createState() => _BalanceOverviewPageState();
}

class _BalanceOverviewPageState extends State<BalanceOverviewPage> {
  late bool hidden = widget.hidden;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: s.overview,
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 8, 21, 20),
              children: [
                GlassPanel(
                  shine: true,
                  light: true,
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            s.totalBalance,
                            style: accountText(
                              15,
                              color: GlassScope.of(context).secondaryInk,
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: hidden ? s.showAmounts : s.hideAmounts,
                            onPressed: () {
                              final value = !hidden;
                              setState(() => hidden = value);
                              widget.onToggleHidden?.call(value);
                            },
                            icon: Icon(
                              hidden
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 19,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          hidden ? '••••' : widget.money(widget.total),
                          textAlign: TextAlign.center,
                          style:
                              accountText(
                                42,
                                weight: FontWeight.w600,
                                spacing: -1.8,
                              ).copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _metric(
                              context,
                              s.income,
                              hidden ? '••••' : widget.money(widget.income),
                              GlassScope.of(context).positive,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _metric(
                              context,
                              s.expense,
                              hidden ? '••••' : widget.money(widget.expense),
                              GlassScope.of(context).negative,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                AccountSectionTitle(s.balanceHistory),
                GlassPanel(
                  light: true,
                  child: BalanceHistoryChart(
                    points: widget.points,
                    hidden: hidden,
                    compact: true,
                  ),
                ),
                const SizedBox(height: 16),
                AccountSectionTitle(s.accounts),
                AccountGroup(
                  children: [
                    for (final row in widget.accounts)
                      AccountCell(
                        title: row['name'] as String? ?? '',
                        subtitle: row['kind'] as String?,
                        glyph: 'gaebcabc89',
                        tint: const Color(0xFF8DBEFF),
                        value: hidden
                            ? '••••'
                            : widget.money(row['balance'] as int? ?? 0),
                        onTap: widget.onSelectAccount == null
                            ? null
                            : () {
                                widget.onSelectAccount!(row['id'] as int);
                                Navigator.maybePop(context);
                              },
                        trailing: row['id'] == widget.selectedAccountId
                            ? const Icon(
                                Icons.check_circle_outline,
                                size: 18,
                                color: Color(0xFF8DBEFF),
                              )
                            : null,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(
    BuildContext context,
    String label,
    String value,
    Color tint,
  ) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: tint.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: Colors.white.withValues(alpha: .05)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: accountText(
            11.5,
            family: 'Inter',
            color: accountMutedColor(context),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: accountText(14, weight: FontWeight.w600, color: tint),
        ),
      ],
    ),
  );
}
