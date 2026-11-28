import 'package:flutter/material.dart';

import '../core/database.dart';
import '../core/money.dart';
import '../core/finance_insights.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';
import 'glass_icon.dart';
import 'label_editor.dart' show editLabel;

const accountColors = [
  Color(0xFF103C2D),
  Color(0xFF1B2F52),
  Color(0xFF4A1F33),
  Color(0xFF4B3416),
  Color(0xFF2A2747),
];

// ---------------------------------------------------------------------------
// Add / edit transaction
// ---------------------------------------------------------------------------

class TransactionComposer extends StatefulWidget {
  final Ledger db;
  final List<Map<String, dynamic>> accounts;
  final List<Map<String, dynamic>> categories;
  final List<Map<String, dynamic>> labels;
  final Map<String, dynamic>? event;
  final bool duplicate;
  final int? payCard;
  final int? initialLabel;
  final String Function(String) category;
  final ValueChanged<List<Map<String, dynamic>>>? onLabelsChanged;
  const TransactionComposer({
    super.key,
    required this.db,
    required this.accounts,
    required this.categories,
    required this.labels,
    required this.category,
    this.onLabelsChanged,
    this.event,
    this.duplicate = false,
    this.payCard,
    this.initialLabel,
  });

  @override
  State<TransactionComposer> createState() => _TransactionComposerState();
}

class _TransactionComposerState extends State<TransactionComposer> {
  late String kind;
  int? source, destination, category;
  late DateTime date;
  final Set<int> tags = {};
  late final TextEditingController amount;
  late final TextEditingController note;
  bool busy = false;
  late List<Map<String, dynamic>> availableLabels;
  String? error;

  AppLocalizations get s => AppLocalizations.of(context);

  @override
  void initState() {
    super.initState();
    availableLabels = List.of(widget.labels);
    final e = widget.event;
    kind = widget.payCard != null ? 'transfer' : '${e?['kind'] ?? 'expense'}';
    if (!const ['income', 'expense', 'transfer'].contains(kind)) {
      kind = 'expense';
    }
    final active = widget.accounts.where((a) => a['archived'] == 0).toList();
    final preferred = active.where((a) => a['preferred'] == 1).firstOrNull;
    source =
        e?['source'] as int? ??
        preferred?['id'] as int? ??
        active.firstOrNull?['id'] as int?;
    if (widget.payCard != null) {
      source =
          active.where((a) => a['kind'] != 'Credit').firstOrNull?['id'] as int?;
      destination = widget.payCard;
    } else {
      destination = e?['destination'] as int?;
    }
    category = e?['category'] as int?;
    date = widget.event == null || widget.duplicate
        ? DateTime.now()
        : DateTime.fromMillisecondsSinceEpoch(e!['stamp'] as int);
    final raw = e == null ? '' : rupees(e['amount'] as int);
    amount = TextEditingController(text: raw.replaceAll(RegExp('[-−₹,]'), ''));
    note = TextEditingController(text: '${e?['note'] ?? ''}');
    if (widget.duplicate) {
      if (!widget.categories.any(
        (c) => c['id'] == category && c['archived'] == 0,
      )) {
        category = null;
      }
      final ids = active.map((a) => a['id']).toSet();
      if (!ids.contains(source)) source = preferred?['id'] as int?;
      if (!ids.contains(destination)) destination = null;
    }
    if (e != null) {
      _loadTags();
    } else if (widget.labels.any(
      (label) => label['id'] == widget.initialLabel,
    )) {
      tags.add(widget.initialLabel!);
    }
  }

  Future<void> _loadTags() async {
    final ids = await widget.db.eventLabels(widget.event!['id'] as int);
    if (!mounted) return;
    setState(
      () => tags
        ..clear()
        ..addAll(ids),
    );
  }

  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  Map<int, String> get _accountOptions => {
    for (final a in widget.accounts.where(
      (a) =>
          a['archived'] == 0 ||
          !widget.duplicate &&
              [
                widget.event?['source'],
                widget.event?['destination'],
              ].contains(a['id']),
    ))
      if (widget.payCard == null || a['kind'] != 'Credit')
        a['id'] as int: a['name'] as String,
  };

  Map<int, String> get _categoryOptions => {
    for (final c in widget.categories.where(
      (c) =>
          c['kind'] == kind &&
          (c['archived'] == 0 ||
              !widget.duplicate && c['id'] == widget.event?['category']),
    ))
      c['id'] as int: widget.category(c['name'] as String),
  };

  String? get _validation {
    try {
      if (parsePaise(amount.text.replaceAll(',', '')) < 1) {
        return s.enterValidAmount;
      }
    } on FormatException {
      return s.enterValidAmount;
    }
    if (source == null || !_accountOptions.containsKey(source)) {
      return s.chooseAccount;
    }
    if (kind != 'transfer') {
      return _categoryOptions.containsKey(category) ? null : s.chooseCategory;
    }
    if (destination == null || source == destination) {
      return s.chooseDifferentAccount;
    }
    final a = widget.accounts.where((a) => a['id'] == source).firstOrNull;
    final b = widget.accounts.where((a) => a['id'] == destination).firstOrNull;
    if (a == null ||
        b == null ||
        (a['bank_id'] ?? a['id']) == (b['bank_id'] ?? b['id'])) {
      return s.chooseDifferentAccount;
    }
    return null;
  }

  Widget _choices({
    required String label,
    required Map<int, String> options,
    required int? selected,
    required ValueChanged<int> select,
    bool categories = false,
  }) {
    final entries = options.entries.toList();
    final visible = entries.take(categories ? 8 : 4).toList();
    final chosen = entries.where((e) => e.key == selected).firstOrNull;
    if (chosen != null && !visible.any((e) => e.key == selected)) {
      visible.add(chosen);
    }
    IconData iconFor(int id, String name) {
      if (categories) {
        final raw =
            widget.categories.where((c) => c['id'] == id).firstOrNull?['name']
                as String? ??
            name;
        final index =
            widget.categories.where((c) => c['id'] == id).firstOrNull?['icon']
                as int? ??
            0;
        return categoryIconFor(raw, index, Theme.of(context).colorScheme);
      }
      final account = widget.accounts.where((a) => a['id'] == id).firstOrNull;
      return AccountCardView.icons[((account?['icon'] as int?) ?? 0).clamp(
        0,
        4,
      )];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final entry in visible)
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width - 40,
                ),
                child: Tooltip(
                  message: entry.value,
                  child: ChoiceChip(
                    avatar: Icon(iconFor(entry.key, entry.value), size: 20),
                    label: Text(
                      entry.value,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    selected: entry.key == selected,
                    onSelected: busy
                        ? null
                        : (_) => setState(() => select(entry.key)),
                  ),
                ),
              ),
            if (entries.length > visible.length)
              ActionChip(
                avatar: const Icon(Icons.search_outlined, size: 20),
                label: Text(s.viewAll),
                onPressed: busy
                    ? null
                    : () async {
                        final picked = await showPaisaroSheet<int>(
                          context: context,
                          builder: (ctx) => SafeArea(
                            top: false,
                            child: SizedBox(
                              height: MediaQuery.sizeOf(ctx).height * .65,
                              child: Column(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Text(
                                      label,
                                      style: Theme.of(ctx).textTheme.titleLarge,
                                    ),
                                  ),
                                  Expanded(
                                    child: ListView(
                                      children: [
                                        for (final entry in entries)
                                          ListTile(
                                            leading: Icon(
                                              iconFor(entry.key, entry.value),
                                            ),
                                            title: Text(entry.value),
                                            selected: selected == entry.key,
                                            trailing: selected == entry.key
                                                ? const Icon(Icons.check)
                                                : null,
                                            onTap: () =>
                                                Navigator.pop(ctx, entry.key),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                        if (picked != null && mounted) {
                          setState(() => select(picked));
                        }
                      },
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _pickDate() async {
    final day = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (day == null || !mounted) return;
    setState(
      () =>
          date = DateTime(day.year, day.month, day.day, date.hour, date.minute),
    );
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(date),
    );
    if (time == null || !mounted) return;
    setState(
      () => date = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
    );
  }

  Future<void> _save() async {
    if (busy) return;
    if (_validation != null) {
      setState(() => error = _validation);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final n = parsePaise(amount.text.replaceAll(',', ''));
      if (n <= 0) throw const FormatException();
      if (source == null) throw const FormatException();
      if (kind == 'transfer') {
        if (destination == null || destination == source) {
          throw const FormatException();
        }
        await widget.db.post(
          'transfer',
          n,
          source!,
          destination: destination,
          note: note.text.trim(),
          date: date,
          edit: widget.duplicate ? null : widget.event?['id'] as int?,
          labels: tags,
        );
      } else {
        if (category == null) throw const FormatException();
        await widget.db.post(
          kind,
          n,
          source!,
          category: category,
          note: note.text.trim(),
          date: date,
          edit: widget.duplicate ? null : widget.event?['id'] as int?,
          labels: tags,
        );
      }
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
    final c = Brand.colors(context);
    final options = _accountOptions;
    final cats = _categoryOptions;
    final insets = MediaQuery.viewInsetsOf(context).bottom;
    final cardName =
        (widget.payCard == null
                ? null
                : widget.accounts
                      .where((a) => a['id'] == widget.payCard)
                      .firstOrNull?['name'])
            as String? ??
        s.creditCard;

    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height - insets - 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 10, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.payCard != null ? s.payBill : s.addTransaction,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      tooltip: s.close,
                      onPressed: busy ? null : () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.payCard == null)
                        KindSelector(
                          value: kind,
                          enabled: !busy,
                          onChanged: (v) => setState(() {
                            kind = v;
                            category = null;
                            destination = null;
                          }),
                        ),
                      const SizedBox(height: 14),
                      TextField(
                        key: const ValueKey('transaction-amount'),
                        controller: amount,
                        autofocus: true,
                        enabled: !busy,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textAlign: TextAlign.center,
                        onChanged: (_) => setState(() => error = null),
                        style: const TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                        ),
                        decoration: InputDecoration(
                          prefixText: '₹ ',
                          prefixStyle: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: c.muted,
                          ),
                          labelText: s.amount,
                          floatingLabelAlignment: FloatingLabelAlignment.center,
                          hintText: '0.00',
                          hintStyle: TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1,
                            color: c.muted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _choices(
                        label: s.account,
                        options: options,
                        selected: source,
                        select: (v) {
                          source = v;
                          if (destination == source) destination = null;
                        },
                      ),
                      if (kind == 'transfer') ...[
                        const SizedBox(height: 12),
                        _choices(
                          label: s.destination,
                          options: widget.payCard != null
                              ? {widget.payCard!: cardName}
                              : {
                                  for (final e in options.entries)
                                    if (e.key != source) e.key: e.value,
                                },
                          selected: destination,
                          select: (v) => destination = v,
                        ),
                      ] else ...[
                        const SizedBox(height: 12),
                        _choices(
                          label: s.category,
                          options: cats,
                          selected: category,
                          categories: true,
                          select: (v) => category = v,
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: PickerTile(
                              icon: Icons.calendar_today_outlined,
                              label: s.date,
                              value: MaterialLocalizations.of(context)
                                  .formatMediumDate(date),
                              onTap: busy ? null : _pickDate,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: PickerTile(
                              icon: Icons.schedule_rounded,
                              label: s.time,
                              value: MaterialLocalizations.of(
                                context,
                              ).formatTimeOfDay(TimeOfDay.fromDateTime(date)),
                              onTap: busy ? null : _pickTime,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: note,
                        enabled: !busy,
                        minLines: 2,
                        maxLines: 5,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          labelText: s.noteOptional,
                          prefixIcon: const Icon(Icons.notes_rounded, size: 19),
                        ),
                      ),
                      if (widget.payCard == null) ...[
                        const SizedBox(height: 14),
                        Text(
                          s.labels,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: c.muted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final label in availableLabels)
                              FilterChip(
                                avatar: Icon(
                                  Icons.label_outline,
                                  size: 16,
                                  color:
                                      Brand.categoryPalette[(label['color']
                                                  as int? ??
                                              0)
                                          .clamp(0, 4)],
                                ),
                                label: Text(label['name'] as String),
                                selected: tags.contains(label['id']),
                                onSelected:
                                    busy ||
                                        tags.length >= 5 &&
                                            !tags.contains(label['id'])
                                    ? null
                                    : (v) => setState(() {
                                        if (v) {
                                          tags.add(label['id'] as int);
                                        } else {
                                          tags.remove(label['id']);
                                        }
                                      }),
                              ),
                            ActionChip(
                              label: Text(s.addLabel),
                              avatar: const Icon(Icons.add, size: 16),
                              onPressed: busy
                                  ? null
                                  : () async {
                                      final before = availableLabels
                                          .map((row) => row['id'])
                                          .toSet();
                                      if (await editLabel(context, widget.db)) {
                                        final rows = await widget.db.rows(
                                          'SELECT * FROM labels ORDER BY name',
                                        );
                                        widget.onLabelsChanged?.call(rows);
                                        if (!mounted) return;
                                        setState(() {
                                          availableLabels = rows;
                                          final added = rows
                                              .where(
                                                (row) =>
                                                    !before.contains(row['id']),
                                              )
                                              .firstOrNull;
                                          if (added != null &&
                                              tags.length < 5) {
                                            tags.add(added['id'] as int);
                                          }
                                        });
                                      }
                                    },
                            ),
                          ],
                        ),
                      ],
                      if (error != null) ...[
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              size: 17,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                error!,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!busy && _validation != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          _validation!,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: c.muted),
                        ),
                      ),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: busy || _validation != null ? null : _save,
                        child: busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(switch (kind) {
                                'income' => s.saveIncome,
                                'transfer' => s.saveTransfer,
                                _ => s.saveExpense,
                              }),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PickerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;
  const PickerTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = Brand.colors(context);
    return Material(
      color: c.elevated,
      borderRadius: BorderRadius.circular(Brand.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Brand.radiusMd),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Brand.radiusMd),
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 12, color: c.muted)),
              const SizedBox(height: 2),
              Row(
                children: [
                  Icon(icon, size: 15, color: c.muted),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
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
}

class KindSelector extends StatelessWidget {
  final String value;
  final bool enabled;
  final ValueChanged<String> onChanged;
  const KindSelector({
    super.key,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final c = Brand.colors(context);
    final items = [
      ('expense', s.expense, Icons.arrow_upward_rounded, c.expense),
      ('income', s.income, Icons.arrow_downward_rounded, c.income),
      ('transfer', s.transfer, Icons.swap_horiz_rounded, c.transfer),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.elevated,
        borderRadius: BorderRadius.circular(Brand.radiusMd),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: Semantics(
                selected: value == item.$1,
                button: true,
                label: item.$2,
                child: InkWell(
                  onTap: enabled ? () => onChanged(item.$1) : null,
                  borderRadius: BorderRadius.circular(10),
                  child: AnimatedContainer(
                    duration: Brand.motion(context, Brand.fast),
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      color: value == item.$1 ? c.surface : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: value == item.$1
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.06),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          item.$3,
                          size: 15,
                          color: value == item.$1 ? item.$4 : c.muted,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            item.$2,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: value == item.$1 ? item.$4 : c.muted,
                            ),
                          ),
                        ),
                      ],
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

// ---------------------------------------------------------------------------
// Add account
// ---------------------------------------------------------------------------

class AccountComposer extends StatefulWidget {
  final Ledger db;
  final List<Map<String, dynamic>> accounts;
  final Map<String, dynamic>? row;
  const AccountComposer({
    super.key,
    required this.db,
    required this.accounts,
    this.row,
  });

  @override
  State<AccountComposer> createState() => _AccountComposerState();
}

class _AccountComposerState extends State<AccountComposer> {
  final name = TextEditingController();
  final opening = TextEditingController();
  final limit = TextEditingController();
  final cycle = TextEditingController(text: '1');
  final due = TextEditingController(text: '1');
  final holder = TextEditingController();
  final lastFour = TextEditingController();
  int icon = 0, color = 1, accent = 0;
  bool customColor = false;
  bool preferred = false, excluded = false;
  String kind = 'Bank';
  int bank = 0;
  bool busy = false;
  String? error;

  AppLocalizations get s => AppLocalizations.of(context);

  @override
  void initState() {
    super.initState();
    final row = widget.row;
    if (row != null) {
      name.text = row['name'] as String;
      holder.text = row['holder'] as String? ?? '';
      lastFour.text = row['last_four'] as String? ?? '';
      kind = row['kind'] as String;
      bank = row['bank_id'] as int? ?? 0;
      icon = row['icon'] as int? ?? 0;
      color = row['color'] as int? ?? 0;
      accent = row['accent'] as int? ?? 0;
      preferred = row['preferred'] == 1;
      excluded = row['included'] == 0;
    }
  }

  @override
  void dispose() {
    name.dispose();
    opening.dispose();
    limit.dispose();
    cycle.dispose();
    due.dispose();
    holder.dispose();
    lastFour.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (busy) return;
    if (widget.row != null && (widget.row!['currency'] ?? 'INR') != 'INR') {
      setState(() => error = s.legacyCurrencyAccountError);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (name.text.trim().isEmpty) throw const FormatException();
      Ledger.validateAccountIdentity(holder.text, lastFour.text, 'INR');
      if (widget.row != null) {
        await widget.db.updateAccount(
          widget.row!['id'] as int,
          name.text,
          archived: widget.row!['archived'] == 1,
          included: !excluded && bank == 0 && kind != 'Credit',
          preferred: preferred,
          icon: icon,
          color: color,
          accent: accent,
          holder: holder.text,
          lastFour: lastFour.text,
          currency: 'INR',
          correctedBalance: opening.text.trim().isEmpty
              ? null
              : parsePaise(opening.text),
        );
        if (mounted) Navigator.pop(context, true);
        return;
      }
      final linked = bank > 0;
      final money = linked
          ? 0
          : parsePaise(opening.text.isEmpty ? '0' : opening.text);
      if (kind == 'Credit') {
        final creditLimit = parsePaise(limit.text);
        final c = int.parse(cycle.text);
        final d = int.parse(due.text);
        if (creditLimit <= 0 || c < 1 || c > 31 || d < 1 || d > 31) {
          throw const FormatException();
        }
        await widget.db.account(
          name.text,
          money,
          kind: kind,
          creditLimit: creditLimit,
          cycle: c,
          due: d,
          holder: holder.text,
          lastFour: lastFour.text,
          icon: icon,
          color: color,
          accent: accent,
          included: !excluded,
          preferred: preferred,
        );
      } else {
        await widget.db.account(
          name.text,
          money,
          kind: kind,
          bankId: linked ? bank : null,
          holder: holder.text,
          lastFour: lastFour.text,
          icon: icon,
          color: color,
          accent: accent,
          included: !excluded,
          preferred: preferred,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = s.accountFormError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Brand.colors(context);
    final insets = MediaQuery.viewInsetsOf(context).bottom;
    final banks = widget.accounts
        .where((a) => a['kind'] == 'Bank' && a['archived'] == 0)
        .toList();
    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height - insets - 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 10, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.row == null ? s.addAccount : s.editAccount,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      tooltip: s.close,
                      onPressed: busy ? null : () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        key: const ValueKey('account-name'),
                        controller: name,
                        autofocus: true,
                        enabled: !busy,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(labelText: s.accountName),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        s.accountType,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: c.muted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final k in const [
                            'Bank',
                            'Cash',
                            'Wallet',
                            'UPI',
                            'Debit',
                            'Credit',
                            'Savings',
                          ])
                            ChoiceChip(
                              label: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth:
                                      MediaQuery.sizeOf(context).width - 112,
                                ),
                                child: Text(switch (k) {
                                  'Bank' => s.bank,
                                  'Cash' => s.cash,
                                  'Wallet' => s.wallet,
                                  'UPI' => s.upi,
                                  'Debit' => s.debitCard,
                                  'Savings' => s.savingsAccount,
                                  _ => s.creditCard,
                                }, maxLines: 3),
                              ),
                              selected: kind == k,
                              onSelected: busy || widget.row != null
                                  ? null
                                  : (_) => setState(() {
                                      kind = k;
                                      if (!customColor) {
                                        color = Ledger.defaultAccountColor(k);
                                      }
                                      bank = 0;
                                      icon = switch (k) {
                                        'Cash' || 'UPI' => 4,
                                        'Debit' || 'Credit' => 2,
                                        'Wallet' => 1,
                                        'Savings' => 3,
                                        _ => 0,
                                      };
                                    }),
                            ),
                        ],
                      ),
                      if (kind == 'Debit' || kind == 'UPI') ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          key: ValueKey('bank-$bank'),
                          initialValue: bank,
                          isExpanded: true,
                          decoration: InputDecoration(labelText: s.linkBank),
                          items: [
                            DropdownMenuItem(
                              value: 0,
                              child: Text(s.independent),
                            ),
                            for (final b in banks)
                              DropdownMenuItem(
                                value: b['id'] as int,
                                child: Text(
                                  b['name'] as String,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: busy || widget.row != null
                              ? null
                              : (v) => setState(() => bank = v ?? 0),
                        ),
                      ],
                      if (kind == 'Credit' && widget.row == null) ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: limit,
                          enabled: !busy,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: s.creditLimit,
                            prefixText: '₹ ',
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: cycle,
                                enabled: !busy,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: s.cycleDay,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: due,
                                enabled: !busy,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: s.dueDay,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),
                      if (widget.row == null)
                        TextField(
                          key: const ValueKey('account-opening'),
                          controller: opening,
                          enabled: !busy && bank == 0,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: kind == 'Credit'
                                ? s.outstanding
                                : s.openingBalance,
                            prefixText: '₹ ',
                            helperText: bank > 0 ? s.independent : null,
                          ),
                        ),
                      if (widget.row != null &&
                          bank == 0 &&
                          kind != 'Credit' &&
                          widget.row!['archived'] != 1) ...[
                        TextField(
                          key: const ValueKey('account-corrected-balance'),
                          controller: opening,
                          enabled: !busy,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: s.correctBalance,
                            prefixText: '₹ ',
                            helperText: s.correctBalanceHelp,
                            helperMaxLines: 3,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (widget.row != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            s.accountLedgerLocked,
                            style: TextStyle(fontSize: 12, color: c.muted),
                          ),
                        ),
                      const SizedBox(height: 12),
                      TextField(
                        key: const ValueKey('account-holder'),
                        controller: holder,
                        enabled: !busy,
                        maxLength: 80,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(labelText: s.accountHolder),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        key: const ValueKey('account-last-four'),
                        controller: lastFour,
                        enabled: !busy,
                        maxLength: 4,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: s.lastFourDigits,
                          prefixText: '•••• ',
                          helperText: s.lastFourHelp,
                          helperMaxLines: 3,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        s.accountIcon,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (var i = 0; i < AccountCardView.icons.length; i++)
                            Tooltip(
                              message: '${s.accountIcon} ${i + 1}',
                              child: Semantics(
                                button: true,
                                selected: icon == i,
                                label: '${s.accountIcon} ${i + 1}',
                                child: InkWell(
                                  onTap: busy
                                      ? null
                                      : () => setState(() => icon = i),
                                  borderRadius: BorderRadius.circular(14),
                                  child: AnimatedContainer(
                                    duration: Brand.motion(
                                      context,
                                      const Duration(milliseconds: 160),
                                    ),
                                    width: 52,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      color: icon == i
                                          ? Theme.of(context)
                                                .colorScheme
                                                .primary
                                                .withValues(alpha: 0.09)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: icon == i
                                            ? Theme.of(context)
                                                  .colorScheme
                                                  .primary
                                            : c.border,
                                        width: icon == i ? 1.5 : 1,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: GlassIcon(
                                      AccountCardView.icons[i],
                                      size: 32,
                                      tint: icon == i
                                          ? Theme.of(context)
                                                .colorScheme
                                                .primary
                                          : c.muted,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      for (final isAccent in [false, true]) ...[
                        Text(
                          isAccent ? s.accentColor : s.primaryColor,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Wrap(
                          spacing: 4,
                          children: [
                            for (var i = 0; i < accountColors.length; i++)
                              IconButton(
                                tooltip:
                                    '${isAccent ? s.accentColor : s.primaryColor} ${i + 1}',
                                isSelected: (isAccent ? accent : color) == i,
                                onPressed: busy
                                    ? null
                                    : () => setState(() {
                                        if (isAccent) {
                                          accent = i;
                                        } else {
                                          color = i;
                                          customColor = true;
                                        }
                                      }),
                                icon: Icon(
                                  (isAccent ? accent : color) == i
                                      ? Icons.check_circle
                                      : Icons.circle,
                                  color: accountColors[i],
                                ),
                              ),
                          ],
                        ),
                      ],
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(s.useDefault),
                        value: preferred,
                        onChanged: busy || widget.row?['archived'] == 1
                            ? null
                            : (v) => setState(() => preferred = v),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(s.excludeBalance),
                        subtitle: bank > 0 || kind == 'Credit'
                            ? Text(s.linkedExcluded)
                            : null,
                        value: excluded || bank > 0 || kind == 'Credit',
                        onChanged: busy || bank > 0 || kind == 'Credit'
                            ? null
                            : (v) => setState(() => excluded = v),
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          error!,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: busy ? null : _save,
                    child: busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(s.saveAccount),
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

// ---------------------------------------------------------------------------
// Manage account
// ---------------------------------------------------------------------------

class AccountManager extends StatefulWidget {
  final Map<String, dynamic> row;
  final Map<String, dynamic>? card;
  final bool hasEntries;
  final Map<String, dynamic>? linkedBank;
  final int linkedCount;
  final bool hidden;
  final String Function(int) money;
  final String Function(String) accountType;
  final void Function(
    String name,
    bool archived,
    bool included,
    bool preferred,
    int icon,
    int color,
  )
  onSave;
  const AccountManager({
    super.key,
    required this.row,
    required this.card,
    required this.hasEntries,
    required this.linkedBank,
    required this.linkedCount,
    required this.hidden,
    required this.money,
    required this.accountType,
    required this.onSave,
  });

  @override
  State<AccountManager> createState() => _AccountManagerState();
}

class _AccountManagerState extends State<AccountManager> {
  late final TextEditingController name;
  late bool archived, included, preferred;
  late int icon, color;
  String? error;

  AppLocalizations get s => AppLocalizations.of(context);

  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: widget.row['name'] as String);
    archived = widget.row['archived'] == 1;
    included = widget.row['included'] == 1;
    preferred = widget.row['preferred'] == 1;
    icon = widget.row['icon'] as int;
    color = widget.row['color'] as int;
  }

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (name.text.trim().isEmpty) {
      setState(
        () => error = s.checkTheAmountAndSelectionsAccountNamesMustBeUnique,
      );
      return;
    }
    if (archived != (widget.row['archived'] == 1)) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(archived ? s.archiveAccount : s.reactivateAccount),
          content: Text(s.archiveAccountHelp),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.confirm),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    widget.onSave(name.text.trim(), archived, included, preferred, icon, color);
    Navigator.pop(context, 'save');
  }

  @override
  Widget build(BuildContext context) {
    final c = Brand.colors(context);
    final row = widget.row;
    final card = widget.card;
    final debt = (-(row['balance'] as int)).clamp(0, 1 << 62);
    final creditLimit = card == null ? 0 : card['credit_limit'] as int;
    final available = creditLimit - debt;
    final util = creditLimit > 0 ? (debt / creditLimit).toDouble() : 0.0;
    final insets = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height - insets - 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 10, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.manageAccount,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      tooltip: s.close,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: AccountCardView.heightFor(context),
                        child: AccountCardView(
                          name: name.text,
                          typeLabel: archived
                              ? s.archived
                              : widget.accountType(row['kind'] as String),
                          balance: widget.money(row['balance'] as int),
                          icon: icon,
                          color: color,
                          holder: row['holder'] as String? ?? '',
                          lastFour: row['last_four'] as String? ?? '',
                          accent: row['accent'] as int? ?? 0,
                          isCredit: card != null,
                          outstanding: card == null ? null : widget.money(debt),
                          available: card == null
                              ? null
                              : '${s.availableCredit} ${widget.money(available)}',
                          utilization: card == null ? null : util,
                          archived: archived,
                          preferred: preferred,
                        ),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.pop(context, 'editDetails'),
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(s.editAccount),
                      ),
                      const SizedBox(height: 12),
                      if (card != null) ...[
                        const SizedBox(height: 8),
                        Panel(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              _metricRow(s.outstanding, widget.money(debt)),
                              const SizedBox(height: 4),
                              _metricRow(
                                s.creditLimit,
                                widget.money(creditLimit),
                              ),
                              const SizedBox(height: 4),
                              _metricRow(
                                s.availableCredit,
                                widget.money(available),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                        value: util.clamp(0, 1),
                                        minHeight: 6,
                                        color: util >= 1
                                            ? c.expense
                                            : Color.lerp(
                                                c.income,
                                                c.warning,
                                                util,
                                              ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${(util * 100).round()}%',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  '${s.cycleDay} ${card['cycle']} · ${s.dueDay} ${card['due']}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: c.muted,
                                  ),
                                ),
                              ),
                              if (debt > creditLimit)
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    s.overLimit,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: c.expense,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (debt > 0)
                          FilledButton.icon(
                            onPressed: () => Navigator.pop(context, 'pay'),
                            icon: const Icon(Icons.payments_outlined, size: 18),
                            label: Text(s.payBill),
                          ),
                        const SizedBox(height: 6),
                        OutlinedButton.icon(
                          onPressed: () => Navigator.pop(context, 'payments'),
                          icon: const Icon(
                            Icons.receipt_long_outlined,
                            size: 18,
                          ),
                          label: Text(s.paymentHistory),
                        ),
                      ],
                      const SizedBox(height: 8),
                      if (widget.linkedBank != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              Icon(
                                Icons.link_rounded,
                                size: 15,
                                color: c.muted,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '${s.linkBank}: ${widget.linkedBank!['name']}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: c.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (widget.linkedCount > 0)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              Icon(
                                Icons.link_rounded,
                                size: 15,
                                color: c.muted,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${s.linkBank}: ${widget.linkedCount}',
                                style: TextStyle(fontSize: 12, color: c.muted),
                              ),
                            ],
                          ),
                        ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(s.archived),
                        subtitle: Text(s.archiveAccountHelp),
                        value: archived,
                        onChanged: (v) => setState(() {
                          archived = v;
                          if (v) preferred = false;
                        }),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.pop(context, 'history'),
                        icon: const Icon(Icons.history_rounded, size: 18),
                        label: Text(s.history),
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          error!,
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                      if (!widget.hasEntries) ...[
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: () => Navigator.pop(context, 'delete'),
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
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(onPressed: _save, child: Text(s.save)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metricRow(String label, String value) =>
      FinancialMetric(label: label, value: value);
}

// ---------------------------------------------------------------------------
// Transaction details
// ---------------------------------------------------------------------------

class TransactionDetailsSheet extends StatelessWidget {
  final IconData? categoryIcon;
  final Color? categoryTint;
  final Map<String, dynamic> row;
  final String amount;
  final List<Map<String, dynamic>> labels;
  final String Function(String) category;
  final String Function(String) eventType;
  const TransactionDetailsSheet({
    super.key,
    this.categoryIcon,
    this.categoryTint,
    required this.row,
    required this.amount,
    required this.labels,
    required this.category,
    required this.eventType,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final c = Brand.colors(context);
    final kind = row['kind'] as String;
    final linked = row['linked_interest'] == 1;
    final editable =
        !linked && const ['income', 'expense', 'transfer'].contains(kind);
    final stamp = DateTime.fromMillisecondsSinceEpoch(row['stamp'] as int);
    final material = MaterialLocalizations.of(context);
    final signed = amount == '••••'
        ? amount
        : kind == 'expense' || kind == 'adjustment_down'
        ? '−$amount'
        : kind == 'income' || kind == 'adjustment_up'
        ? '+$amount'
        : amount;
    final heading = category(row['title'] as String? ?? eventType(kind));

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CategoryGlyph(
                  (row['title'] as String?) ??
                      switch (kind) {
                        'emi' => 'Loan Interest',
                        'lend' => 'Other Expenses',
                        'transfer' => 'Transfer',
                        _ => 'Other Income',
                      },
                  size: 48,
                  iconOverride: categoryIcon,
                  tintOverride: categoryTint,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        heading,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      StatusPill(
                        eventType(kind),
                        color: Brand.typeColor(context, kind),
                      ),
                    ],
                  ),
                ),
                if (editable)
                  PopupMenuButton<String>(
                    tooltip: s.transactionActions,
                    icon: const Icon(Icons.more_horiz, size: 24),
                    onSelected: (action) => Navigator.pop(context, action),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.edit_outlined),
                          title: Text(s.edit),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'copy',
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.copy_outlined),
                          title: Text(s.duplicate),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.delete_outline, color: c.expense),
                          title: Text(
                            s.deleteTransaction,
                            style: TextStyle(color: c.expense),
                          ),
                        ),
                      ),
                    ],
                  ),
                IconButton(
                  tooltip: s.close,
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: MoneyText(
                signed,
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.2,
                  color: kind == 'income'
                      ? c.income
                      : kind == 'transfer'
                      ? c.transfer
                      : Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(height: 1, color: c.border),
            const SizedBox(height: 6),
            _detailRow(
              context,
              Icons.account_balance_wallet_outlined,
              s.account,
              row['account'] as String,
            ),
            if (row['target'] != null)
              _detailRow(
                context,
                Icons.arrow_forward_rounded,
                s.destination,
                row['target'] as String,
              ),
            if (row['title'] != null)
              _detailRow(
                context,
                Icons.category_outlined,
                s.category,
                category(row['title'] as String),
              ),
            _detailRow(
              context,
              Icons.schedule_rounded,
              s.date,
              '${material.formatMediumDate(stamp)} · ${material.formatTimeOfDay(TimeOfDay.fromDateTime(stamp))}',
            ),
            if ((row['note'] as String).trim().isNotEmpty)
              _detailRow(
                context,
                Icons.notes_rounded,
                s.note,
                row['note'] as String,
              ),
            if (labels.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.label_outline_rounded, size: 18, color: c.muted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (final l in labels)
                            StatusPill(
                              l['name'] as String,
                              color: accountColors[(l['color'] as int) % 5],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (linked)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Icon(Icons.link_rounded, size: 16, color: c.muted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${s.emi} · ${s.interest}',
                        style: TextStyle(fontSize: 12, color: c.muted),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 18),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    final c = Brand.colors(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: c.muted),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 12, color: c.muted)),
                const SizedBox(height: 1),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Filters
// ---------------------------------------------------------------------------

class FilterDraft {
  final HistoryOrder order;
  final bool cleared;
  final String query;
  final String? kind;
  final int? account, category, label;
  final DateTimeRange? range;
  final int? minimum, maximum;
  const FilterDraft({
    required this.cleared,
    this.order = HistoryOrder.newest,
    this.query = '',
    this.kind,
    this.account,
    this.category,
    this.label,
    this.range,
    this.minimum,
    this.maximum,
  });
}

class FiltersSheet extends StatefulWidget {
  final String query;
  final String? kind;
  final int? account, category, label;
  final DateTimeRange? range;
  final int? minimum, maximum;
  final List<Map<String, dynamic>> accounts, categories, labels;
  final String Function(String) categoryName;
  const FiltersSheet({
    super.key,
    required this.query,
    required this.kind,
    required this.account,
    required this.category,
    required this.label,
    required this.range,
    this.minimum,
    this.maximum,
    required this.accounts,
    required this.categories,
    required this.labels,
    required this.categoryName,
  });

  @override
  State<FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<FiltersSheet> {
  late final TextEditingController text;
  late final TextEditingController minimum, maximum;
  String? amountError;
  String? kind;
  int? account, category, label;
  DateTimeRange? range;

  AppLocalizations get s => AppLocalizations.of(context);

  @override
  void initState() {
    super.initState();
    text = TextEditingController(text: widget.query);
    minimum = TextEditingController(
      text: widget.minimum == null
          ? ''
          : rupees(widget.minimum!).replaceAll('₹', '').replaceAll(',', ''),
    );
    maximum = TextEditingController(
      text: widget.maximum == null
          ? ''
          : rupees(widget.maximum!).replaceAll('₹', '').replaceAll(',', ''),
    );
    kind = widget.kind;
    account = widget.account;
    category = widget.category;
    label = widget.label;
    range = widget.range;
  }

  @override
  void dispose() {
    text.dispose();
    minimum.dispose();
    maximum.dispose();
    super.dispose();
  }

  Future<void> _customRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
      initialDateRange: range,
    );
    if (picked != null && mounted) setState(() => range = picked);
  }

  FilterDraft _draft({bool cleared = false}) => FilterDraft(
    cleared: cleared,
    query: cleared ? '' : text.text.trim(),
    kind: cleared ? null : kind,
    account: cleared ? null : account,
    category: cleared ? null : category,
    label: cleared ? null : label,
    range: cleared ? null : range,
    minimum: cleared || minimum.text.trim().isEmpty
        ? null
        : parsePaise(minimum.text),
    maximum: cleared || maximum.text.trim().isEmpty
        ? null
        : parsePaise(maximum.text),
  );

  @override
  Widget build(BuildContext context) {
    final c = Brand.colors(context);
    final now = DateUtils.dateOnly(DateTime.now());
    final shortcuts = <String, DateTimeRange>{
      s.today: DateTimeRange(start: now, end: now),
      s.yesterday: DateTimeRange(
        start: now.subtract(const Duration(days: 1)),
        end: now.subtract(const Duration(days: 1)),
      ),
      s.thisWeek: DateTimeRange(
        start: now.subtract(Duration(days: now.weekday - 1)),
        end: now.add(Duration(days: 7 - now.weekday)),
      ),
      s.thisMonth: DateTimeRange(
        start: DateTime(now.year, now.month),
        end: DateTime(now.year, now.month + 1, 0),
      ),
      s.lastMonth: DateTimeRange(
        start: DateTime(now.year, now.month - 1),
        end: DateTime(now.year, now.month, 0),
      ),
    };
    final insets = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height - insets - 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 10, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.filters,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      tooltip: s.close,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: text,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          labelText: s.search,
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String?>(
                        key: ValueKey('kind-$kind'),
                        initialValue: kind,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: s.type),
                        items: [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text(s.all),
                          ),
                          DropdownMenuItem(
                            value: 'income',
                            child: Text(s.income),
                          ),
                          DropdownMenuItem(
                            value: 'expense',
                            child: Text(s.expense),
                          ),
                          DropdownMenuItem(
                            value: 'transfer',
                            child: Text(s.transfer),
                          ),
                        ],
                        onChanged: (v) => setState(() => kind = v),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int?>(
                        key: ValueKey('account-$account'),
                        initialValue: account,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: s.account),
                        items: [
                          DropdownMenuItem<int?>(
                            value: null,
                            child: Text(s.all),
                          ),
                          for (final a in widget.accounts)
                            DropdownMenuItem(
                              value: a['id'] as int,
                              child: Text(
                                a['name'] as String,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) => setState(() => account = v),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int?>(
                        key: ValueKey('category-$category'),
                        initialValue: category,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: s.category),
                        items: [
                          DropdownMenuItem<int?>(
                            value: null,
                            child: Text(s.all),
                          ),
                          for (final x in widget.categories)
                            DropdownMenuItem(
                              value: x['id'] as int,
                              child: Text(
                                widget.categoryName(x['name'] as String),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) => setState(() => category = v),
                      ),
                      if (widget.labels.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int?>(
                          key: ValueKey('label-$label'),
                          initialValue: label,
                          isExpanded: true,
                          decoration: InputDecoration(labelText: s.labels),
                          items: [
                            DropdownMenuItem<int?>(
                              value: null,
                              child: Text(s.all),
                            ),
                            for (final x in widget.labels)
                              DropdownMenuItem(
                                value: x['id'] as int,
                                child: Text(
                                  x['name'] as String,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (v) => setState(() => label = v),
                        ),
                      ],
                      const SizedBox(height: 14),
                      TextField(
                        controller: minimum,
                        key: const ValueKey('filter-minimum'),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(labelText: s.minimumAmount),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: maximum,
                        key: const ValueKey('filter-maximum'),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(labelText: s.maximumAmount),
                      ),
                      if (amountError != null)
                        Text(
                          amountError!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      const SizedBox(height: 14),
                      Text(
                        s.period,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: c.muted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final entry in shortcuts.entries)
                            ChoiceChip(
                              label: Text(entry.key),
                              selected: range == entry.value,
                              onSelected: (_) =>
                                  setState(() => range = entry.value),
                            ),
                          ActionChip(
                            avatar: const Icon(
                              Icons.date_range_rounded,
                              size: 15,
                            ),
                            label: Text(s.dateRange),
                            onPressed: _customRange,
                          ),
                        ],
                      ),
                      if (range != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            '${MaterialLocalizations.of(context).formatShortDate(range!.start)} – ${MaterialLocalizations.of(context).formatShortDate(range!.end)}',
                            style: TextStyle(fontSize: 12, color: c.muted),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () =>
                            Navigator.pop(context, _draft(cleared: true)),
                        child: Text(s.resetFilters),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: () {
                          try {
                            final draft = _draft();
                            if ((draft.minimum ?? 0) < 0 ||
                                (draft.maximum ?? 0) < 0 ||
                                draft.minimum != null &&
                                    draft.maximum != null &&
                                    draft.minimum! > draft.maximum!) {
                              throw const FormatException();
                            }
                            Navigator.pop(context, draft);
                          } on FormatException {
                            setState(() => amountError = s.invalidAmount);
                          }
                        },
                        child: Text(s.applyFilters),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
