import 'package:flutter/material.dart';

import '../core/database.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';
import 'emi_calculator.dart';
import 'loan_screens.dart';

import 'package:paisaro_glass/paisaro_glass.dart';

class LoansPage extends StatefulWidget {
  final Ledger db;
  final String Function(int) money;
  const LoansPage({super.key, required this.db, required this.money});
  @override
  State<LoansPage> createState() => _LoansPageState();
}

class _LoansPageState extends State<LoansPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  late Future<List<Map<String, dynamic>>> rows;

  Future<List<Map<String, dynamic>>> load() => widget.db.rows(
    """SELECT l.*,SUM(i.interest) interest,SUM(CASE WHEN paid IS NULL THEN i.principal ELSE 0 END) remaining,COUNT(*) scheduled_months,COUNT(paid) done,MIN(CASE WHEN paid IS NULL THEN i.due END) next,MIN(CASE WHEN paid IS NULL THEN i.principal+i.interest END) next_amount FROM loans l JOIN installments i ON i.loan=l.id GROUP BY l.id ORDER BY l.id DESC""",
  );

  void _reload() {
    if (!mounted) return;
    setState(() {
      rows = load();
    });
  }

  @override
  void initState() {
    super.initState();
    rows = load();
  }

  Future<void> _addLoan() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddLoanPage(db: widget.db, money: widget.money),
      ),
    );
    if (saved == true) _reload();
  }

  Future<void> _openDetails(Map<String, dynamic> loan) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LoanDetailsPage(
          db: widget.db,
          loanId: loan['id'] as int,
          money: widget.money,
        ),
      ),
    );
    _reload();
  }

  Future<void> _openSchedule(Map<String, dynamic> loan) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LoanSchedulePage(
          db: widget.db,
          loanId: loan['id'] as int,
          money: widget.money,
          title: loan['name'] as String,
          lender: loan['lender'] as String,
        ),
      ),
    );
    _reload();
  }

  Future<void> _openHistory() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EmiHistoryPage(db: widget.db, money: widget.money),
      ),
    );
    _reload();
  }

  Future<void> calculator() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EmiCalculatorPage(money: widget.money)),
    );
  }

  Widget _dashboard(List<Map<String, dynamic>> data) {
    final outstanding = data.fold<int>(
      0,
      (sum, loan) => sum + (loan['remaining'] as int),
    );
    final principal = data.fold<int>(
      0,
      (sum, loan) => sum + (loan['principal'] as int),
    );
    final progress = principal == 0
        ? 0.0
        : (1 - outstanding / principal).clamp(0.0, 1.0);
    final due = data.where((loan) => loan['next'] != null).toList()
      ..sort((a, b) => (a['next'] as int).compareTo(b['next'] as int));
    final next = due.firstOrNull;
    final accent = GlassScope.of(context).skin.accent;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassPanel(
        light: true,
        radius: 23,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.outstanding,
                        style: glassText(
                          13,
                          family: 'Inter',
                          color: GlassScope.of(context).secondaryInk,
                        ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          widget.money(outstanding),
                          style: glassText(30, weight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox.square(
                  dimension: 74,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 7,
                        backgroundColor: GlassScope.of(context).hairline,
                        color: accent,
                      ),
                      Text(
                        '${(progress * 100).round()}%',
                        style: glassText(13, weight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (next != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  GlassGlyph(
                    'g6268583ae',
                    size: 17,
                    color: GlassScope.of(context).secondaryInk,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      '${s.nextDue} · ${next['name']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: glassText(12.5, family: 'Inter'),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      MaterialLocalizations.of(context).formatMediumDate(
                        DateTime.fromMillisecondsSinceEpoch(
                          next['next'] as int,
                        ),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: glassText(
                        12,
                        family: 'Inter',
                        color: GlassScope.of(context).secondaryInk,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                _action(Icons.calculate_outlined, s.emiCalculator, calculator),
                _action(
                  Icons.calendar_month_outlined,
                  s.installments,
                  next == null ? null : () => _openSchedule(next),
                ),
                _action(Icons.history_rounded, s.history, _openHistory),
                _action(Icons.add_rounded, s.addLoan, _addLoan),
              ],
            ),
            if (next != null) ...[
              const SizedBox(height: 12),
              GlassAction(
                text: s.payEmi,
                leading: const GlassGlyph('g34fcf2b4f', size: 18),
                onPressed: () => _openDetails(next),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _action(IconData icon, String label, VoidCallback? onTap) => Expanded(
    child: Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: GlassScope.of(context).hairline,
                  border: Border.all(color: Colors.white24),
                ),
                child: Icon(
                  icon,
                  size: 19,
                  color: onTap == null
                      ? GlassScope.of(context).mutedInk
                      : GlassScope.of(context).ink,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: glassText(10.5, family: 'Inter'),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _loanCard(Map<String, dynamic> loan) {
    final skin = GlassScope.of(context).skin;
    final done = loan['done'] as int;
    final total = loan['scheduled_months'] as int;
    final progress = total == 0 ? 0.0 : done / total;
    final next = loan['next'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassTap(
        label: loan['name'] as String,
        onTap: () => _openDetails(loan),
        child: GlassPanel(
          light: true,
          radius: 23,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: GlassScope.of(context).link
                          .withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: GlassScope.of(context).hairline,
                      ),
                    ),
                    child: Center(
                      child: GlassGlyph(
                        'g1ed5bd1a6',
                        size: 24,
                        color: GlassScope.of(context).link,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loan['name'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: glassText(17, weight: FontWeight.w600),
                        ),
                        Text(
                          loan['lender'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: glassText(
                            13,
                            family: 'Inter',
                            color: GlassScope.of(context).secondaryInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (next != null)
                    Flexible(
                      child: Container(
                        height: 25,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: skin.accent.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(50),
                          border: Border.all(
                            color: GlassScope.of(context).hairline,
                          ),
                        ),
                        child: Center(
                          widthFactor: 1,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              MaterialLocalizations.of(context)
                                  .formatMediumDate(
                                    DateTime.fromMillisecondsSinceEpoch(
                                      next as int,
                                    ),
                                  ),
                              style: glassText(
                                11.4,
                                weight: FontWeight.w600,
                                color: GlassScope.of(context).link,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '$done / $total ${s.installmentPaid}',
                      style: glassText(12.5, family: 'Inter'),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      '${widget.money(loan['remaining'] as int)} ${s.remaining}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: glassText(12.5, family: 'Inter'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  backgroundColor: GlassScope.of(context).hairline,
                  color: skin.accent,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s.monthlyEmi,
                      style: glassText(
                        12.5,
                        family: 'Inter',
                        color: GlassScope.of(context).secondaryInk,
                      ),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      widget.money((loan['next_amount'] as int?) ?? 0),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: glassText(14, weight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(s.loans),
      actions: [
        IconButton(
          tooltip: s.emiCalculator,
          onPressed: calculator,
          icon: const Icon(Icons.calculate_outlined),
        ),
        IconButton(
          tooltip: s.addLoan,
          onPressed: _addLoan,
          icon: const Icon(Icons.add),
        ),
      ],
    ),
    body: FutureBuilder(
      future: rows,
      builder: (ctx, snap) {
        if (snap.hasError) return Text(s.failed);
        if (!snap.hasData) return const LinearProgressIndicator();
        final data = snap.data!;
        if (data.isEmpty) {
          final empty = EmptyState(
            icon: Icons.calendar_month_outlined,
            title: s.emptyLoans,
            message: s.loanEmptyHelp,
            action: FilledButton.icon(
              onPressed: _addLoan,
              icon: const Icon(Icons.add_rounded),
              label: Text(s.addLoan),
            ),
          );
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: GlassPanel(
                light: true,
                radius: 23,
                padding: const EdgeInsets.all(16),
                child: empty,
              ),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          itemCount: data.length + 1,
          itemBuilder: (ctx, i) =>
              i == 0 ? _dashboard(data) : _loanCard(data[i - 1]),
        );
      },
    ),
  );
}
