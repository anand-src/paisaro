import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import '../core/database.dart';
import '../core/money.dart';
import '../l10n/app_localizations.dart';
import 'account_widgets.dart';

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
  String filter = 'all';

  Future<List<Map<String, dynamic>>> load() => widget.db.rows(
    'SELECT * FROM iou_balances ORDER BY remaining=0,stamp DESC',
  );

  void _reload() {
    if (!mounted) return;
    setState(() {
      records = load();
    });
  }

  @override
  void initState() {
    super.initState();
    records = load();
  }

  Future<void> _newRecord() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => IouEditorPage(db: widget.db, money: widget.money),
      ),
    );
    if (saved == true) _reload();
  }

  Future<void> _details(Map<String, dynamic> record) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            IouDetailsPage(db: widget.db, record: record, money: widget.money),
      ),
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: s.ious,
              onBack: () => Navigator.maybePop(context),
              actionGlyph: 'gfef0672f0',
              actionLabel: s.ious,
              onAction: _newRecord,
            ),
          ),
          Expanded(
            child: FutureBuilder(
              future: records,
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
                final data = snap.data!;
                final receive = data
                    .where((r) => r['kind'] == 'lend')
                    .fold<int>(0, (sum, r) => sum + (r['remaining'] as int));
                final payable = data
                    .where((r) => r['kind'] != 'lend')
                    .fold<int>(0, (sum, r) => sum + (r['remaining'] as int));
                final open = data.where((r) => (r['remaining'] as int) > 0);
                final settled = data
                    .where((r) => (r['remaining'] as int) == 0)
                    .toList();
                final filtered = open.where((r) {
                  if (filter == 'lent') return r['kind'] == 'lend';
                  if (filter == 'borrowed') return r['kind'] != 'lend';
                  return true;
                }).toList();
                String people(bool lent) {
                  final count = open
                      .where((r) => (r['kind'] == 'lend') == lent)
                      .map((r) => (r['person'] as String).trim().toLowerCase())
                      .toSet()
                      .length;
                  if (s.localeName != 'en') return '$count ${s.person}';
                  return count == 1 ? '1 person' : '$count people';
                }

                final ratio = receive + payable == 0
                    ? 0.0
                    : receive / (receive + payable);
                return ListView(
                  padding: const EdgeInsets.fromLTRB(21, 12, 21, 20),
                  children: [
                    GlassPanel(
                      light: true,
                      radius: 23,
                      padding: const EdgeInsets.fromLTRB(17, 15, 17, 13),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _summary(
                                  context,
                                  'To receive',
                                  widget.money(receive),
                                  GlassScope.of(context).positive,
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 46,
                                color: GlassScope.of(context).hairline,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _summary(
                                  context,
                                  'To pay',
                                  widget.money(payable),
                                  GlassScope.of(context).negative,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 6,
                              backgroundColor: GlassScope.of(context).hairline,
                              color: GlassScope.of(context).positive,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  people(true),
                                  style: accountMuted(context, 12),
                                ),
                              ),
                              Text(
                                people(false),
                                style: accountMuted(context, 12),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    AccountSectionTitle(
                      'Open records',
                      action:
                          '${open.length} ${open.isEmpty ? '' : s.active.toLowerCase()}',
                    ),
                    _FilterBar(
                      value: filter,
                      onChanged: (value) => setState(() => filter = value),
                    ),
                    const SizedBox(height: 12),
                    if (filtered.isEmpty)
                      GlassPanel(
                        light: true,
                        radius: 23,
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            GlassGlyph(
                              'g4267efef9',
                              size: 34,
                              color: accountLink(context),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              open.isEmpty && settled.isEmpty
                                  ? s.emptyIous
                                  : s.noResults,
                              textAlign: TextAlign.center,
                              style: accountText(16, weight: FontWeight.w600),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              s.lendingEmptyHelp,
                              textAlign: TextAlign.center,
                              style: accountMuted(context, 13),
                            ),
                          ],
                        ),
                      )
                    else
                      AccountGroup(
                        children: [
                          for (final r in filtered)
                            _IouCell(
                              record: r,
                              money: widget.money,
                              onTap: () => _details(r),
                            ),
                        ],
                      ),
                    if (settled.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      AccountSectionTitle(s.settled),
                      AccountGroup(
                        children: [
                          for (final r in settled)
                            _IouCell(
                              record: r,
                              money: widget.money,
                              settled: true,
                              onTap: () => _details(r),
                            ),
                        ],
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 6, 21, 12),
            child: GlassAction(
              text: 'New record',
              leading: const GlassGlyph('gfef0672f0', size: 20),
              onPressed: _newRecord,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summary(
    BuildContext context,
    String label,
    String value,
    Color? color,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: accountMuted(context, 12.5)),
      const SizedBox(height: 5),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          value,
          maxLines: 1,
          style: accountText(
            20,
            weight: FontWeight.w600,
            color: color,
            spacing: -.4,
          ),
        ),
      ),
    ],
  );
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final items = [('all', 'All'), ('lent', s.lent), ('borrowed', s.borrowed)];
    return GlassPanel(
      light: true,
      radius: 30,
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(item.$1),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 42),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    color: value == item.$1
                        ? accountSkin(context).accent
                        : Colors.transparent,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    item.$2,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: accountText(
                      13,
                      weight: FontWeight.w500,
                      color: value == item.$1
                          ? Colors.white
                          : GlassScope.of(context).light
                          ? GlassScope.of(context).mutedInk
                          : Colors.white.withValues(alpha: .8),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PersonAvatar extends StatelessWidget {
  const _PersonAvatar(this.name, {this.size = 50});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8D3049), Color(0xFF3B1723)],
        ),
        border: Border.all(color: GlassScope.of(context).hairline),
      ),
      child: Center(
        child: Text(
          initial,
          style: accountText(
            size * .38,
            weight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _IouCell extends StatelessWidget {
  const _IouCell({
    required this.record,
    required this.money,
    this.settled = false,
    this.onTap,
  });
  final Map<String, dynamic> record;
  final String Function(int) money;
  final bool settled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final lent = record['kind'] == 'lend';
    final remaining = record['remaining'] as int;
    final due = record['due'] as int?;
    final date = due ?? (record['stamp'] as int);
    final subtitle = settled
        ? MaterialLocalizations.of(context)
              .formatMediumDate(DateTime.fromMillisecondsSinceEpoch(date))
        : '${s.dueDate} ${MaterialLocalizations.of(context).formatMediumDate(DateTime.fromMillisecondsSinceEpoch(date))}';
    return AccountCell(
      title: record['person'] as String,
      subtitle: subtitle,
      leadingWidget: _PersonAvatar(record['person'] as String, size: 50),
      trailing: settled
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: GlassScope.of(context).positive.withValues(alpha: .13),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                s.settled,
                style: accountText(
                  11.5,
                  color: GlassScope.of(context).positive,
                ),
              ),
            )
          : Text(
              '${lent ? '+' : '−'}${money(remaining)}',
              maxLines: 1,
              style: accountText(
                14,
                weight: FontWeight.w600,
                color: lent ? GlassScope.of(context).positive : null,
              ),
            ),
      onTap: onTap,
    );
  }
}

// ---------------------------------------------------------------------------
// 079 New IOU
// ---------------------------------------------------------------------------

class IouEditorPage extends StatefulWidget {
  const IouEditorPage({super.key, required this.db, required this.money});
  final Ledger db;
  final String Function(int) money;

  @override
  State<IouEditorPage> createState() => _IouEditorPageState();
}

class _IouEditorPageState extends State<IouEditorPage> {
  final amount = TextEditingController();
  final person = TextEditingController();
  final note = TextEditingController();
  List<Map<String, dynamic>> accounts = [];
  int? account;
  DateTime? due;
  bool lent = true, busy = false;
  String? error;

  AppLocalizations get s => AppLocalizations.of(context);

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    final rows = await widget.db.rows(
      "SELECT * FROM accounts WHERE archived=0 AND kind!='Credit' ORDER BY preferred DESC,id",
    );
    if (!mounted) return;
    setState(() {
      accounts = rows;
      account = rows.firstOrNull?['id'] as int?;
    });
  }

  @override
  void dispose() {
    amount.dispose();
    person.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> _pickAccount() async {
    final picked = await _pickFromList(
      context,
      accounts,
      account,
      (a) => a['name'] as String,
      (a) => a['id'] as int,
      (a) => widget.money(a['balance'] as int? ?? 0),
    );
    if (picked != null) setState(() => account = picked);
  }

  Future<void> _pickDue() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: due ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (picked != null) setState(() => due = picked);
  }

  Future<void> _save() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final value = parsePaise(amount.text);
      if (account == null) throw const FormatException();
      await widget.db.createIou(
        person.text,
        value,
        account!,
        lent,
        DateTime.now(),
        due: due,
        note: note.text.trim(),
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

  @override
  Widget build(BuildContext context) {
    final chosen = accounts.where((a) => a['id'] == account).firstOrNull;
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: 'New record',
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 10, 21, 24),
              children: [
                GlassPanel(
                  light: true,
                  radius: 30,
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: [
                      for (final value in [true, false])
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => lent = value),
                            child: Container(
                              height: 42,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24),
                                color: lent == value
                                    ? accountSkin(context).accent
                                    : Colors.transparent,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                value ? s.lent : s.borrowed,
                                style: accountText(
                                  13,
                                  color: lent == value
                                      ? Colors.white
                                      : GlassScope.of(context).light
                                      ? GlassScope.of(context).mutedInk
                                      : Colors.white.withValues(alpha: .8),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Center(child: Text(s.amount, style: accountMuted(context, 14))),
                Center(
                  child: SizedBox(
                    width: 290,
                    child: TextField(
                      controller: amount,
                      enabled: !busy,
                      textAlign: TextAlign.center,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: accountText(
                        44,
                        weight: FontWeight.w600,
                        spacing: -1.8,
                      ),
                      decoration: GlassInputDecoration(
                        hintText: '0.00',
                        hintStyle: accountText(
                          40,
                          weight: FontWeight.w600,
                          color: accountMutedColor(context),
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                        prefixText: '₹ ',
                        prefixStyle: accountText(
                          28,
                          family: 'Inter',
                          color: accountMutedColor(context),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                AccountGroup(
                  children: [
                    _input(
                      controller: person,
                      label: s.person,
                      icon: Icons.person_outline_rounded,
                    ),
                    AccountCell(
                      title: s.account,
                      glyph: chosen == null
                          ? 'gaebcabc89'
                          : accountGlyph(chosen['kind'] as String),
                      tint: chosen == null
                          ? accountMutedColor(context)
                          : accountTint(chosen['kind'] as String),
                      value: chosen?['name'] as String?,
                      onTap: accounts.isEmpty ? null : _pickAccount,
                    ),
                    AccountCell(
                      title: s.dueDate,
                      glyph: 'g6268583ae',
                      tint: const Color(0xFF8DBEFF),
                      value: due == null
                          ? 'Optional'
                          : MaterialLocalizations.of(context)
                                .formatMediumDate(due!),
                      onTap: _pickDue,
                    ),
                    _input(controller: note, label: s.noteOptional),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  lent
                      ? 'Money lent goes out of the selected account. Record each repayment when it comes in.'
                      : 'Money borrowed comes into the selected account. Record each repayment you make.',
                  style: accountMuted(context, 13),
                ),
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
              text: 'Save record',
              leading: const GlassGlyph('g34fcf2b4f', size: 20),
              busy: busy,
              onPressed: _save,
            ),
          ),
        ],
      ),
    );
  }

  Widget _input({
    required TextEditingController controller,
    required String label,
    IconData? icon,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: TextField(
      controller: controller,
      enabled: !busy,
      style: accountText(14.5, spacing: -.2),
      cursorColor: accountLink(context),
      decoration: GlassInputDecoration(
        labelText: label,
        isDense: true,
        suffixIcon: icon == null ? null : Icon(icon, size: 20),
        labelStyle: accountMuted(context, 12.5),
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// 080 IOU details
// ---------------------------------------------------------------------------

class IouDetailsPage extends StatefulWidget {
  const IouDetailsPage({
    super.key,
    required this.db,
    required this.record,
    required this.money,
  });
  final Ledger db;
  final Map<String, dynamic> record;
  final String Function(int) money;

  @override
  State<IouDetailsPage> createState() => _IouDetailsPageState();
}

class _IouDetailsPageState extends State<IouDetailsPage> {
  late Map<String, dynamic> record;
  bool loading = true;
  List<Map<String, dynamic>> payments = [];

  AppLocalizations get s => AppLocalizations.of(context);
  int get principal => record['principal'] as int;
  int get remaining => record['remaining'] as int;
  int get repaid => principal - remaining;

  @override
  void initState() {
    super.initState();
    record = widget.record;
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await widget.db.rows(
        'SELECT e.id,e.stamp,e.amount,a.name FROM iou_payments p JOIN events e ON e.id=p.event JOIN accounts a ON a.id=e.source WHERE iou=${record['id'] as int} ORDER BY stamp DESC',
      );
      final current = (await widget.db.rows(
        'SELECT * FROM iou_balances WHERE id=${record['id'] as int}',
      )).firstOrNull;
      final accountRows = await widget.db.rows('SELECT id,name FROM accounts');
      if (!mounted) return;
      setState(() {
        if (current != null) record = current;
        _lastAccounts = accountRows;
        payments = rows;
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _repay({bool settle = false}) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RepaymentPage(
          db: widget.db,
          record: record,
          money: widget.money,
          settle: settle,
        ),
      ),
    );
    if (changed == true && mounted) await _load();
  }

  Future<void> _reverse(Map<String, dynamic> payment) async {
    final reversed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ReverseRepaymentPage(
          db: widget.db,
          record: record,
          payment: payment,
          money: widget.money,
        ),
      ),
    );
    if (reversed == true && mounted) {
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.repaymentDeleted)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lent = record['kind'] == 'lend';
    final percent = principal == 0 ? 0.0 : (repaid / principal).clamp(0.0, 1.0);
    final due = record['due'] as int?;
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: record['person'] as String,
              onBack: () => Navigator.maybePop(context),
              actionGlyph: 'g0cc87882c',
              actionLabel: s.paymentHistory,
              onAction: payments.isEmpty
                  ? null
                  : () => _reverse(payments.first),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 4, 21, 24),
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
                                  lent ? 'To receive' : 'To pay',
                                  style: accountMuted(context, 13),
                                ),
                                const SizedBox(height: 5),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    widget.money(remaining),
                                    maxLines: 1,
                                    style: accountText(
                                      34,
                                      weight: FontWeight.w600,
                                      spacing: -1.5,
                                    ),
                                  ),
                                ),
                                if (due != null) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: accountSkin(context).accent
                                          .withValues(alpha: .15),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '${s.dueDate} ${MaterialLocalizations.of(context).formatMediumDate(DateTime.fromMillisecondsSinceEpoch(due))}',
                                      style: accountText(
                                        11.5,
                                        color: accountLink(context),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          _IouRing(
                            percent: percent,
                            value: '${(percent * 100).round()}%',
                            caption: 'repaid',
                            size: 108,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Divider(
                        height: 1,
                        color: GlassScope.of(context).hairline,
                      ),
                      const SizedBox(height: 11),
                      Row(
                        children: [
                          Expanded(
                            child: _metric(
                              context,
                              lent ? 'Lent' : 'Borrowed',
                              widget.money(principal),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 42,
                            color: GlassScope.of(context).hairline,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _metric(
                              context,
                              'Repaid',
                              widget.money(repaid),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                AccountSectionTitle('Record details'),
                AccountGroup(
                  children: [
                    _detail(
                      context,
                      'Date',
                      MaterialLocalizations.of(context).formatMediumDate(
                        DateTime.fromMillisecondsSinceEpoch(
                          record['stamp'] as int,
                        ),
                      ),
                    ),
                    _detail(
                      context,
                      s.account,
                      record['source'] == null
                          ? '—'
                          : _accountName(record['source'] as int),
                    ),
                    _detail(
                      context,
                      'Note',
                      (record['note'] as String? ?? '').isEmpty
                          ? '—'
                          : record['note'] as String,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                AccountSectionTitle(
                  'Repayments',
                  action: '${payments.length} ${s.loanPaymentsCount}',
                ),
                if (loading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (payments.isEmpty)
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
                      for (final p in payments)
                        AccountCell(
                          title: 'Partial payment',
                          subtitle:
                              '${MaterialLocalizations.of(context).formatMediumDate(DateTime.fromMillisecondsSinceEpoch(p['stamp'] as int))} · ${p['name']}',
                          glyph: 'g2c5c279f0',
                          tint: const Color(0xFF80CEC4),
                          trailing: Text(
                            '+${widget.money(p['amount'] as int? ?? 0)}',
                            style: accountText(
                              14,
                              weight: FontWeight.w600,
                              color: GlassScope.of(context).positive,
                            ),
                          ),
                          onTap: () => _reverse(p),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 6, 21, 12),
            child: GlassAction(
              text: 'Record repayment',
              leading: const GlassGlyph('gfef0672f0', size: 20),
              onPressed: remaining > 0 ? () => _repay() : null,
            ),
          ),
        ],
      ),
    );
  }

  String _accountName(int id) {
    final rows = _lastAccounts.where((a) => a['id'] == id);
    return rows.firstOrNull?['name'] as String? ?? 'Account';
  }

  List<Map<String, dynamic>> _lastAccounts = const [];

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

  Widget _detail(BuildContext context, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 13),
    child: Row(
      children: [
        Expanded(child: Text(label, style: accountMuted(context, 13))),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: accountText(13.5, weight: FontWeight.w500),
          ),
        ),
      ],
    ),
  );
}

class _IouRing extends StatelessWidget {
  const _IouRing({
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
      painter: _IouRingPainter(
        percent: percent,
        accent: accountSkin(context).accent,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: accountText(
              size * .25,
              weight: FontWeight.w600,
              spacing: -.6,
            ),
          ),
          Text(caption, style: accountMuted(context, size * .115)),
        ],
      ),
    ),
  );
}

class _IouRingPainter extends CustomPainter {
  const _IouRingPainter({required this.percent, required this.accent});
  final double percent;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * .085;
    final center = size.center(Offset.zero);
    final radius = (size.width - stroke) / 2;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = Colors.white.withValues(alpha: .09),
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * percent.clamp(0.0, 1.0),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = accent,
    );
  }

  @override
  bool shouldRepaint(covariant _IouRingPainter old) =>
      old.percent != percent || old.accent != accent;
}

// ---------------------------------------------------------------------------
// 081 Repayment
// ---------------------------------------------------------------------------

class RepaymentPage extends StatefulWidget {
  const RepaymentPage({
    super.key,
    required this.db,
    required this.record,
    required this.money,
    this.settle = false,
  });
  final Ledger db;
  final Map<String, dynamic> record;
  final String Function(int) money;
  final bool settle;

  @override
  State<RepaymentPage> createState() => _RepaymentPageState();
}

class _RepaymentPageState extends State<RepaymentPage> {
  late final TextEditingController amount;
  List<Map<String, dynamic>> accounts = [];
  int? account;
  DateTime date = DateTime.now();
  bool busy = false;
  String? error;

  AppLocalizations get s => AppLocalizations.of(context);
  int get remaining => widget.record['remaining'] as int;
  int get principal => widget.record['principal'] as int;
  int get repaid => principal - remaining;

  @override
  void initState() {
    super.initState();
    amount = TextEditingController(
      text: widget.settle
          ? rupees(remaining).replaceAll(RegExp('[₹,]'), '')
          : '',
    );
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    final rows = await widget.db.rows(
      "SELECT * FROM accounts WHERE archived=0 AND kind!='Credit' ORDER BY preferred DESC,id",
    );
    if (!mounted) return;
    setState(() {
      accounts = rows;
      account = rows.firstOrNull?['id'] as int?;
    });
  }

  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  int? get entered {
    try {
      return parsePaise(amount.text);
    } on FormatException {
      return null;
    }
  }

  Future<void> _pickAccount() async {
    final picked = await _pickFromList(
      context,
      accounts,
      account,
      (a) => a['name'] as String,
      (a) => a['id'] as int,
      (a) => widget.money(a['balance'] as int? ?? 0),
    );
    if (picked != null) setState(() => account = picked);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime.fromMillisecondsSinceEpoch(
        widget.record['stamp'] as int,
      ),
      lastDate: DateTime(2200),
    );
    if (picked != null) setState(() => date = picked);
  }

  Future<void> _save() async {
    if (busy) return;
    final value = entered;
    if (value == null || value < 1 || value > remaining || account == null) {
      setState(() => error = s.enterValidAmount);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.db.repayIou(
        widget.record['id'] as int,
        value,
        account!,
        date,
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

  @override
  Widget build(BuildContext context) {
    final chosen = accounts.where((a) => a['id'] == account).firstOrNull;
    final value = entered ?? 0;
    final total = (repaid + value).clamp(0, principal);
    final left = (remaining - value).clamp(0, remaining);
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: 'Record repayment',
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 10, 21, 24),
              children: [
                Center(
                  child: Text(
                    'Amount from ${widget.record['person']}',
                    style: accountMuted(context, 14),
                  ),
                ),
                Center(
                  child: SizedBox(
                    width: 290,
                    child: TextField(
                      controller: amount,
                      enabled: !busy,
                      textAlign: TextAlign.center,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(() => error = null),
                      style: accountText(
                        44,
                        weight: FontWeight.w600,
                        spacing: -1.8,
                      ),
                      decoration: GlassInputDecoration(
                        hintText: '0.00',
                        hintStyle: accountText(
                          40,
                          weight: FontWeight.w600,
                          color: accountMutedColor(context),
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                        prefixText: '₹ ',
                        prefixStyle: accountText(
                          28,
                          family: 'Inter',
                          color: accountMutedColor(context),
                        ),
                      ),
                    ),
                  ),
                ),
                Center(
                  child: GestureDetector(
                    onTap: () {
                      amount.text = rupees(remaining)
                          .replaceAll(RegExp('[₹,]'), '');
                      setState(() {});
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: GlassScope.of(context).positive
                            .withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        s.settleInFull,
                        style: accountText(
                          12,
                          color: GlassScope.of(context).positive,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                AccountGroup(
                  children: [
                    AccountCell(
                      title: 'Deposit to',
                      glyph: chosen == null
                          ? 'gaebcabc89'
                          : accountGlyph(chosen['kind'] as String),
                      tint: chosen == null
                          ? accountMutedColor(context)
                          : accountTint(chosen['kind'] as String),
                      value: chosen?['name'] as String?,
                      onTap: accounts.isEmpty ? null : _pickAccount,
                    ),
                    AccountCell(
                      title: s.loanPaymentDate,
                      glyph: 'g6268583ae',
                      tint: const Color(0xFFFF8797),
                      value: MaterialLocalizations.of(context)
                          .formatMediumDate(date),
                      onTap: _pickDate,
                    ),
                    AccountCell(
                      title: 'Note',
                      glyph: 'g85f05d1a0',
                      tint: const Color(0xFFFF8797),
                      value: (widget.record['note'] as String? ?? '').isEmpty
                          ? '—'
                          : widget.record['note'] as String,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                AccountSectionTitle('After payment'),
                GlassPanel(
                  light: true,
                  radius: 23,
                  padding: const EdgeInsets.fromLTRB(17, 14, 17, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: _metric(
                          context,
                          'Total repaid',
                          widget.money(total),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 42,
                        color: GlassScope.of(context).hairline,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _metric(
                          context,
                          s.outstanding,
                          widget.money(left),
                        ),
                      ),
                    ],
                  ),
                ),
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
              text: 'Record ${widget.money(value)}',
              leading: const GlassGlyph('g34fcf2b4f', size: 20),
              busy: busy,
              onPressed: _save,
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
        style: accountText(17, weight: FontWeight.w600, spacing: -.3),
      ),
    ],
  );
}

// ---------------------------------------------------------------------------
// 082 Reverse repayment
// ---------------------------------------------------------------------------

class ReverseRepaymentPage extends StatefulWidget {
  const ReverseRepaymentPage({
    super.key,
    required this.db,
    required this.record,
    required this.payment,
    required this.money,
  });
  final Ledger db;
  final Map<String, dynamic> record;
  final Map<String, dynamic> payment;
  final String Function(int) money;

  @override
  State<ReverseRepaymentPage> createState() => _ReverseRepaymentPageState();
}

class _ReverseRepaymentPageState extends State<ReverseRepaymentPage> {
  bool busy = false;
  String? error;

  AppLocalizations get s => AppLocalizations.of(context);

  Future<void> _reverse() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.db.removeIouPayment(widget.payment['id'] as int);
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
    final payment = widget.payment['amount'] as int? ?? 0;
    final remaining = widget.record['remaining'] as int;
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: 'Payment details',
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 12, 21, 24),
              children: [
                Center(
                  child: Container(
                    width: 118,
                    height: 118,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          accountSkin(context).accent.withValues(alpha: .55),
                          accountSkin(context).accent.withValues(alpha: .08),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: .12),
                      ),
                    ),
                    child: const Center(
                      child: GlassGlyph('g2c5c279f0', size: 42),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  s.reverseRepayment,
                  textAlign: TextAlign.center,
                  style: accountText(28, weight: FontWeight.w600, spacing: -1),
                ),
                const SizedBox(height: 8),
                Text(
                  'The ${widget.money(payment)} payment will be removed from ${widget.payment['name']} and ${widget.record['person']}’s outstanding amount will return to ${widget.money(remaining + payment)}.',
                  textAlign: TextAlign.center,
                  style: accountMuted(context, 13.5),
                ),
                const SizedBox(height: 20),
                AccountGroup(
                  children: [
                    _detail(
                      context,
                      'Person',
                      widget.record['person'] as String,
                    ),
                    _detail(
                      context,
                      'Date',
                      MaterialLocalizations.of(context).formatMediumDate(
                        DateTime.fromMillisecondsSinceEpoch(
                          widget.payment['stamp'] as int,
                        ),
                      ),
                    ),
                    _detail(
                      context,
                      s.account,
                      widget.payment['name'] as String? ?? '—',
                    ),
                    _detail(context, s.amount, widget.money(payment)),
                  ],
                ),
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
            padding: const EdgeInsets.fromLTRB(21, 6, 21, 6),
            child: GlassAction(
              text: 'Reverse repayment',
              busy: busy,
              onPressed: _reverse,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 0, 21, 12),
            child: GlassAction(
              text: 'Keep payment',
              onPressed: busy ? null : () => Navigator.pop(context, false),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detail(BuildContext context, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 13),
    child: Row(
      children: [
        Expanded(child: Text(label, style: accountMuted(context, 13))),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: accountText(13.5, weight: FontWeight.w500),
          ),
        ),
      ],
    ),
  );
}

Future<int?> _pickFromList(
  BuildContext context,
  List<Map<String, dynamic>> rows,
  int? selected,
  String Function(Map<String, dynamic>) title,
  int Function(Map<String, dynamic>) id,
  String Function(Map<String, dynamic>)? subtitle,
) => showModalBottomSheet<int>(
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
              for (final row in rows)
                AccountCell(
                  title: title(row),
                  subtitle: subtitle?.call(row),
                  leadingWidget: row['kind'] is String
                      ? Container(
                          width: 37,
                          height: 37,
                          decoration: BoxDecoration(
                            color: accountTint(row['kind'] as String)
                                .withValues(alpha: .09),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Center(
                            child: GlassGlyph(
                              accountGlyph(row['kind'] as String),
                              size: 20,
                              color: accountTint(row['kind'] as String),
                            ),
                          ),
                        )
                      : null,
                  trailing: id(row) == selected
                      ? GlassGlyph(
                          'g832266c79',
                          size: 16,
                          color: accountLink(context),
                        )
                      : null,
                  onTap: () => Navigator.pop(ctx, id(row)),
                ),
            ],
          ),
        ),
      ),
    ),
  ),
);
