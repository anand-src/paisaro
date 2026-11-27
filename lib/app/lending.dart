import 'package:flutter/material.dart';

import '../core/database.dart';
import '../core/money.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';

class LendingPage extends StatefulWidget {
  final Ledger db;
  final String Function(int) money;
  const LendingPage({super.key, required this.db, required this.money});
  @override
  State<LendingPage> createState() => _LendingPageState();
}

class _LendingPageState extends State<LendingPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  late Future<List<Map<String, dynamic>>> records;
  Future<List<Map<String, dynamic>>> load() => widget.db.rows(
    'SELECT * FROM iou_balances ORDER BY remaining=0,stamp DESC',
  );
  @override
  void initState() {
    super.initState();
    records = load();
  }

  Future<void> record([Map<String, dynamic>? r, int? preset]) async {
    final accounts = await widget.db.rows(
      "SELECT * FROM accounts WHERE archived=0 AND kind!='Credit' ORDER BY preferred DESC,id",
    );
    if (!mounted) return;
    var person = '',
        note = '',
        input = preset == null
            ? ''
            : rupees(preset).replaceAll(RegExp('[₹,]'), ''),
        lent = true,
        busy = false;
    int? account = accounts.firstOrNull?['id'];
    DateTime? due;
    String? error;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(r == null ? s.ious : s.repayment),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (r == null) ...[
                  DropdownButtonFormField<bool>(
                    initialValue: lent,
                    items: [
                      DropdownMenuItem(value: true, child: Text(s.lent)),
                      DropdownMenuItem(value: false, child: Text(s.borrowed)),
                    ],
                    onChanged: (v) => set(() => lent = v!),
                  ),
                  TextFormField(
                    decoration: InputDecoration(labelText: s.person),
                    onChanged: (v) => person = v,
                  ),
                  TextFormField(
                    decoration: InputDecoration(labelText: s.noteOptional),
                    onChanged: (v) => note = v,
                  ),
                  TextButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        firstDate: DateTime(1900),
                        lastDate: DateTime(2200),
                        initialDate: due ?? DateTime.now(),
                      );
                      if (picked != null && ctx.mounted) {
                        set(() => due = picked);
                      }
                    },
                    child: Text(
                      due == null
                          ? s.dueDate
                          : MaterialLocalizations.of(ctx)
                                .formatMediumDate(due!),
                    ),
                  ),
                ],
                if (r != null)
                  Text('${r['person']} · ${widget.money(r['remaining'])}'),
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
                  onChanged: (v) => account = v,
                ),
                TextFormField(
                  initialValue: input,
                  decoration: InputDecoration(labelText: s.amount),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (v) => input = v,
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
                        final amount = parsePaise(input);
                        if (r == null) {
                          await widget.db.createIou(
                            person,
                            amount,
                            account!,
                            lent,
                            DateTime.now(),
                            due: due,
                            note: note,
                          );
                        } else {
                          await widget.db.repayIou(
                            r['id'],
                            amount,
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
    );
    if (saved == true && mounted) {
      setState(() {
        records = load();
      });
    }
  }

  Future<void> _reverse(int event) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.deletePrompt),
        content: Text(s.reverseRepayment),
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
    );
    if (ok != true) return;
    try {
      await widget.db.removeIouPayment(event);
      if (mounted) {
        setState(() {
          records = load();
        });
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.repaymentDeleted)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.failed)));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(s.ious)),
    floatingActionButton: FloatingActionButton(
      tooltip: s.ious,
      onPressed: record,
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
              icon: Icons.handshake_outlined,
              title: s.emptyIous,
              message: s.lendingEmptyHelp,
              action: FilledButton.icon(
                onPressed: record,
                icon: const Icon(Icons.add_rounded),
                label: Text(s.ious),
              ),
            ),
          );
        }
        final receive = data
            .where((r) => r['kind'] == 'lend')
            .fold<int>(0, (sum, r) => sum + (r['remaining'] as int));
        final payable = data
            .where((r) => r['kind'] != 'lend')
            .fold<int>(0, (sum, r) => sum + (r['remaining'] as int));
        return ListView(
          padding: Brand.inset,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FinancialMetric(
                      label: s.totalToReceive,
                      value: widget.money(receive),
                      color: Brand.incomeOf(context),
                    ),
                    FinancialMetric(
                      label: s.totalToPay,
                      value: widget.money(payable),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            for (final r in data)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ExpansionTile(
                  leading: CategoryGlyph(
                    r['kind'] == 'lend' ? 'Other Expenses' : 'Other Income',
                  ),
                  title: Text(r['person']),
                  subtitle: Text(
                    '${r['kind'] == 'lend' ? s.lent : s.borrowed} · ${r['remaining'] == 0
                        ? s.settled
                        : r['due'] != null && DateTime.fromMillisecondsSinceEpoch(r['due']).isBefore(DateUtils.dateOnly(DateTime.now()))
                        ? s.overdue
                        : s.pending} · ${widget.money(r['remaining'])}',
                  ),
                  childrenPadding: const EdgeInsets.all(16),
                  children: [
                    MoneyText(
                      '${s.principal}  ${widget.money(r['principal'])}',
                    ),
                    if (r['due'] != null)
                      Text(
                        '${s.dueDate}  ${MaterialLocalizations.of(ctx).formatMediumDate(DateTime.fromMillisecondsSinceEpoch(r['due']))}',
                      ),
                    if (r['note'] != '') Text(r['note']),
                    FutureBuilder(
                      future: widget.db.rows(
                        'SELECT e.id,e.stamp,e.amount,a.name FROM iou_payments p JOIN events e ON e.id=p.event JOIN accounts a ON a.id=e.source WHERE iou=${r['id'] as int} ORDER BY stamp DESC',
                      ),
                      builder: (ctx, snap) => Column(
                        children: [
                          for (final p in snap.data ?? [])
                            ListTile(
                              title: Text(p['name']),
                              subtitle: Text(
                                MaterialLocalizations.of(ctx).formatMediumDate(
                                  DateTime.fromMillisecondsSinceEpoch(
                                    p['stamp'],
                                  ),
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  MoneyText(widget.money(p['amount'])),
                                  IconButton(
                                    tooltip: s.reverseRepayment,
                                    icon: const Icon(Icons.undo),
                                    onPressed: () => _reverse(p['id'] as int),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (r['remaining'] > 0)
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: () => record(r),
                              child: Text(s.repayment),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => record(r, r['remaining'] as int),
                              child: Text(s.settleInFull),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    ),
  );
}
