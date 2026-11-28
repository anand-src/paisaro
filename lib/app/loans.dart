import 'package:flutter/material.dart';

import '../core/database.dart';
import '../core/emi.dart';
import '../core/money.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';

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
  bool openingForm = false;
  Future<List<Map<String, dynamic>>> load() => widget.db.rows(
    """SELECT l.*,SUM(i.interest) interest,SUM(CASE WHEN paid IS NULL THEN i.principal ELSE 0 END) remaining,COUNT(*) scheduled_months,COUNT(paid) done,MIN(CASE WHEN paid IS NULL THEN i.due END) next FROM loans l JOIN installments i ON i.loan=l.id GROUP BY l.id ORDER BY l.id DESC""",
  );
  @override
  void initState() {
    super.initState();
    rows = load();
  }

  Future<void> form([Map<String, dynamic>? loan]) async {
    if (openingForm) return;
    openingForm = true;
    try {
      await _form(loan);
    } finally {
      openingForm = false;
    }
  }

  Future<void> _form(Map<String, dynamic>? loan) async {
    final accounts = await widget.db.rows(
      "SELECT * FROM accounts WHERE archived=0 AND kind!='Credit' ORDER BY preferred DESC,id",
    );
    if (!mounted) return;
    final next = loan == null
        ? null
        : (await widget.db.query(
            'SELECT * FROM installments WHERE loan=? AND paid IS NULL ORDER BY number LIMIT 1',
            [loan['id']],
          )).firstOrNull;
    if (!mounted || loan != null && next == null) return;
    int? account =
        accounts.where((a) => a['id'] == loan?['account']).firstOrNull?['id'] ??
        accounts.firstOrNull?['id'];
    var date = DateTime.now(), existing = true, busy = false;
    var custom = false, customAmount = '';
    final fields = {
      s.groupName: '',
      s.lender: '',
      s.principal: '',
      s.rate: '0',
      s.tenure: '',
      s.dueDay: '1',
      s.noteOptional: '',
    };
    String? error;
    final formKey = GlobalKey<FormState>();
    String? validateField(String key, String? value) {
      final text = value?.trim() ?? '';
      if (key == s.noteOptional) return null;
      if (text.isEmpty) return s.fieldRequired;
      try {
        if (key == s.principal && parsePaise(text) <= 0) {
          return s.enterValidAmount;
        }
        if (key == s.rate &&
            (parsePaise(text) < 0 || parsePaise(text) > 100000)) {
          return s.loanRateValidation;
        }
        if (key == s.tenure && (int.parse(text) < 1 || int.parse(text) > 600)) {
          return s.loanTermValidation;
        }
        if (key == s.dueDay && (int.parse(text) < 1 || int.parse(text) > 31)) {
          return s.loanDayValidation;
        }
      } catch (_) {
        return key == s.tenure
            ? s.loanTermValidation
            : key == s.dueDay
            ? s.loanDayValidation
            : key == s.rate
            ? s.loanRateValidation
            : s.enterValidAmount;
      }
      return null;
    }

    Widget emiPreview() {
      try {
        final principal = parsePaise(fields[s.principal]!);
        final rate = parsePaise(fields[s.rate]!);
        final months = int.parse(fields[s.tenure]!);
        final automatic = schedule(principal, rate, months);
        final plan = custom
            ? schedule(
                principal,
                rate,
                months,
                customEmi: parsePaise(customAmount),
              )
            : automatic;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MoneyText(
                '${s.automaticEmi}: ${widget.money(automatic.first.principal + automatic.first.interest)}',
              ),
              if (custom)
                MoneyText(
                  '${s.customEmi}: ${widget.money(parsePaise(customAmount))}',
                ),
              Text('${s.installments}: ${plan.length}'),
              MoneyText(
                '${s.finalInstallment}: ${widget.money(plan.last.principal + plan.last.interest)}',
              ),
            ],
          ),
        );
      } catch (_) {
        return const SizedBox.shrink();
      }
    }

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => PopScope(
          canPop: !busy,
          child: AlertDialog(
            title: Text(loan == null ? s.loans : s.payEmi),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (accounts.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Text(
                            s.loanAccountRequired,
                            style: TextStyle(
                              color: Theme.of(ctx).colorScheme.error,
                            ),
                          ),
                        ),
                      if (loan == null) ...[
                        for (final key in fields.keys)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: TextFormField(
                              initialValue: fields[key],
                              enabled: !busy,
                              validator: (value) => validateField(key, value),
                              decoration: InputDecoration(
                                labelText: key,
                                prefixText: key == s.principal ? '₹ ' : null,
                              ),
                              keyboardType:
                                  [
                                    s.principal,
                                    s.rate,
                                    s.tenure,
                                    s.dueDay,
                                  ].contains(key)
                                  ? const TextInputType.numberWithOptions(
                                      decimal: true,
                                    )
                                  : TextInputType.text,
                              onChanged: (v) => set(() => fields[key] = v),
                            ),
                          ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(s.customEmi),
                          subtitle: Text(s.customEmiHelp),
                          value: custom,
                          onChanged: busy
                              ? null
                              : (value) => set(() => custom = value),
                        ),
                        if (custom)
                          TextFormField(
                            initialValue: customAmount,
                            enabled: !busy,
                            validator: (value) {
                              try {
                                schedule(
                                  parsePaise(fields[s.principal]!),
                                  parsePaise(fields[s.rate]!),
                                  int.parse(fields[s.tenure]!),
                                  customEmi: parsePaise(value!),
                                );
                                return null;
                              } catch (_) {
                                return s.loanCustomValidation;
                              }
                            },
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: s.customEmi,
                              prefixText: '₹ ',
                            ),
                            onChanged: (value) =>
                                set(() => customAmount = value),
                          ),
                        emiPreview(),
                        SwitchListTile(
                          title: Text(s.existing),
                          value: existing,
                          onChanged: busy
                              ? null
                              : (v) => set(() => existing = v),
                        ),
                        Text(
                          s.loanStartDate,
                          style: Theme.of(ctx).textTheme.labelLarge,
                        ),
                        TextButton(
                          onPressed: busy
                              ? null
                              : () async {
                                  final picked = await showDatePicker(
                                    context: ctx,
                                    initialDate: date,
                                    firstDate: DateTime(1900),
                                    lastDate: DateTime(2200),
                                  );
                                  if (ctx.mounted && picked != null) {
                                    set(() => date = picked);
                                  }
                                },
                          child: Text(
                            MaterialLocalizations.of(ctx)
                                .formatMediumDate(date),
                          ),
                        ),
                      ],
                      if (loan != null) ...[
                        Text(loan['name']),
                        FinancialMetric(
                          label: s.scheduledInstallment,
                          value: widget.money(
                            (next!['principal'] as int) +
                                (next['interest'] as int),
                          ),
                        ),
                        Text(
                          s.fullInstallmentHelp,
                          style: Theme.of(ctx).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 16),
                      ],
                      DropdownButtonFormField<int>(
                        initialValue: account,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: s.account),
                        items: [
                          for (final a in accounts)
                            DropdownMenuItem(
                              value: a['id'] as int,
                              child: Text(a['name']),
                            ),
                        ],
                        onChanged: busy ? null : (v) => account = v,
                      ),
                      if (error != null) Text(error!),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(ctx),
                child: Text(s.cancel),
              ),
              FilledButton(
                onPressed: busy || accounts.isEmpty
                    ? null
                    : () async {
                        if (busy) return;
                        if (!formKey.currentState!.validate()) return;
                        set(() => busy = true);
                        try {
                          if (loan == null) {
                            await widget.db.createLoan(
                              fields[s.groupName]!,
                              fields[s.lender]!,
                              account!,
                              parsePaise(fields[s.principal]!),
                              parsePaise(fields[s.rate]!),
                              int.parse(fields[s.tenure]!),
                              date,
                              int.parse(fields[s.dueDay]!),
                              existing,
                              fields[s.noteOptional]!,
                              customEmi: custom
                                  ? parsePaise(customAmount)
                                  : null,
                            );
                          } else {
                            await widget.db.payInstallment(
                              loan['id'],
                              next!['number'] as int,
                              account!,
                              DateTime.now(),
                            );
                          }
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
      ),
    );
    if (saved == true && mounted) {
      setState(() {
        rows = load();
      });
    }
  }

  Future<void> editEmi(Map<String, dynamic> loan) async {
    if (openingForm) return;
    openingForm = true;
    try {
      final unpaid = await widget.db.query(
        'SELECT * FROM installments WHERE loan=? AND paid IS NULL ORDER BY number',
        [loan['id']],
      );
      if (!mounted || unpaid.isEmpty) return;
      final saved = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _ScheduledEmiDialog(
          db: widget.db,
          loan: loan,
          unpaid: unpaid,
          money: widget.money,
        ),
      );
      if (mounted && saved == true) {
        setState(() {
          rows = load();
        });
      }
    } finally {
      openingForm = false;
    }
  }

  Future<void> calculator() async {
    final principal = TextEditingController();
    final rate = TextEditingController(text: '0');
    final months = TextEditingController();
    List<Installment>? result;
    String? error;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(s.emiCalculator),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: principal,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: s.principal),
                ),
                TextField(
                  controller: rate,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: s.rate),
                ),
                TextField(
                  controller: months,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: s.tenure),
                ),
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                  ),
                if (result != null) ...[
                  const SizedBox(height: 12),
                  MoneyText(
                    '${s.monthlyEmi}  ${widget.money(result!.first.principal + result!.first.interest)}',
                  ),
                  MoneyText(
                    '${s.totalInterest}  ${widget.money(result!.fold<int>(0, (sum, i) => sum + i.interest))}',
                  ),
                  MoneyText(
                    '${s.totalPayment}  ${widget.money(result!.fold<int>(0, (sum, i) => sum + i.principal + i.interest))}',
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(s.close),
            ),
            FilledButton(
              onPressed: () {
                try {
                  final plan = schedule(
                    parsePaise(principal.text),
                    parsePaise(rate.text),
                    int.parse(months.text.trim()),
                  );
                  set(() {
                    result = plan;
                    error = null;
                  });
                } on FormatException {
                  set(() {
                    result = null;
                    error = s.failed;
                  });
                }
              },
              child: Text(s.calculate),
            ),
          ],
        ),
      ),
    );
    principal.dispose();
    rate.dispose();
    months.dispose();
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
      ],
    ),
    floatingActionButton: FloatingActionButton(
      tooltip: s.loans,
      onPressed: form,
      child: const Icon(Icons.add),
    ),
    body: FutureBuilder(
      future: rows,
      builder: (ctx, snap) {
        if (snap.hasError) return Text(s.failed);
        if (!snap.hasData) return const LinearProgressIndicator();
        final data = snap.data!;
        if (data.isEmpty) {
          return Center(
            child: EmptyState(
              icon: Icons.calendar_month_outlined,
              title: s.emptyLoans,
              message: s.loanEmptyHelp,
              action: FilledButton.icon(
                onPressed: form,
                icon: const Icon(Icons.add_rounded),
                label: Text(s.loans),
              ),
            ),
          );
        }
        return ListView.builder(
          padding: Brand.inset,
          itemCount: data.length,
          itemBuilder: (ctx, i) {
            final l = data[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ExpansionTile(
                leading: const CategoryGlyph('Loan Interest'),
                title: Text(l['name']),
                subtitle: Text(
                  '${s.remaining}  ${widget.money(l['remaining'])}',
                ),
                childrenPadding: const EdgeInsets.all(16),
                children: [
                  Text(l['lender']),
                  for (final key in {
                    s.principal: l['principal'],
                    s.interest: l['interest'],
                    s.totalPayment:
                        (l['principal'] as int) + (l['interest'] as int),
                  }.entries)
                    FinancialMetric(
                      label: key.key,
                      value: widget.money(key.value),
                    ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value:
                        1 - (l['remaining'] as int) / (l['principal'] as int),
                  ),
                  Text(
                    '${s.installments}  ${l['done']} / ${l['scheduled_months']}',
                  ),
                  if (l['next'] != null) ...[
                    Text(
                      '${s.nextDue}  ${MaterialLocalizations.of(ctx).formatMediumDate(DateTime.fromMillisecondsSinceEpoch(l['next']))}',
                    ),
                    FilledButton(
                      onPressed: () => form(l),
                      child: Text(s.payEmi),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => editEmi(l),
                      icon: const Icon(Icons.edit_outlined),
                      label: Text(s.editScheduledEmi),
                    ),
                  ],
                  FutureBuilder(
                    future: widget.db.rows(
                      'SELECT * FROM installments WHERE loan=${l['id'] as int} ORDER BY number',
                    ),
                    builder: (ctx, ss) => Column(
                      children: [
                        for (final p in ss.data ?? [])
                          Semantics(
                            container: true,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Icon(
                                        p['paid'] == null
                                            ? Icons.schedule
                                            : Icons.check,
                                        size: 20,
                                      ),
                                      Text(
                                        p['paid'] == null
                                            ? s.pending
                                            : s.installmentPaid,
                                      ),
                                      Text(
                                        MaterialLocalizations.of(
                                          ctx,
                                        ).formatMediumDate(
                                          DateTime.fromMillisecondsSinceEpoch(
                                            p['due'],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  MoneyText(
                                    widget.money(
                                      p['principal'] + p['interest'],
                                    ),
                                    style: Theme.of(ctx).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${s.principal} ${widget.money(p['principal'])} · ${s.interest} ${widget.money(p['interest'])}',
                                    style: Theme.of(ctx).textTheme.bodySmall,
                                  ),
                                  const Divider(),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ),
  );
}

class _ScheduledEmiDialog extends StatefulWidget {
  const _ScheduledEmiDialog({
    required this.db,
    required this.loan,
    required this.unpaid,
    required this.money,
  });
  final Ledger db;
  final Map<String, dynamic> loan;
  final List<Map<String, dynamic>> unpaid;
  final String Function(int) money;
  @override
  State<_ScheduledEmiDialog> createState() => _ScheduledEmiDialogState();
}

class _ScheduledEmiDialogState extends State<_ScheduledEmiDialog> {
  late final TextEditingController amount;
  bool busy = false;
  String? error;
  int get remaining =>
      widget.unpaid.fold<int>(0, (sum, row) => sum + (row['principal'] as int));
  List<Installment>? get preview {
    try {
      return schedule(
        remaining,
        widget.loan['rate'] as int,
        widget.unpaid.length,
        customEmi: parsePaise(amount.text),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    final value =
        (widget.unpaid.first['principal'] as int) +
        (widget.unpaid.first['interest'] as int);
    amount = TextEditingController(
      text: '${value ~/ 100}.${(value % 100).toString().padLeft(2, '0')}',
    );
  }

  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy || preview == null) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.db.updateScheduledEmi(
        widget.loan['id'] as int,
        parsePaise(amount.text),
        expectedNextNumber: widget.unpaid.first['number'] as int,
        expectedRemaining: remaining,
        expectedNextAmount:
            (widget.unpaid.first['principal'] as int) +
            (widget.unpaid.first['interest'] as int),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error = AppLocalizations.of(context).scheduleChangedError;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context), plan = preview;
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: Text(s.editScheduledEmi),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.emiEditHelp),
                const SizedBox(height: 16),
                TextField(
                  key: const ValueKey('scheduled-emi-input'),
                  controller: amount,
                  enabled: !busy,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: s.monthlyEmi,
                    prefixText: '₹ ',
                    errorText: plan == null ? s.loanCustomValidation : null,
                    errorMaxLines: 4,
                  ),
                  onChanged: (_) => setState(() => error = null),
                ),
                const SizedBox(height: 16),
                FinancialMetric(
                  label: s.remaining,
                  value: widget.money(remaining),
                ),
                if (plan != null) ...[
                  Text('${s.futureInstallments}: ${plan.length}'),
                  FinancialMetric(
                    label: s.totalInterest,
                    value: widget.money(
                      plan.fold<int>(0, (sum, i) => sum + i.interest),
                    ),
                  ),
                  FinancialMetric(
                    label: s.remainingPayable,
                    value: widget.money(
                      plan.fold<int>(
                        0,
                        (sum, i) => sum + i.principal + i.interest,
                      ),
                    ),
                  ),
                  FinancialMetric(
                    label: s.finalInstallment,
                    value: widget.money(
                      plan.last.principal + plan.last.interest,
                    ),
                  ),
                ],
                if (error != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: busy || plan == null ? null : save,
            child: Text(s.save),
          ),
        ],
      ),
    );
  }
}
