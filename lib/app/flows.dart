import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import '../core/database.dart';
import '../core/money.dart';
import '../core/finance_insights.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';
import 'account_widgets.dart';
import 'label_editor.dart' show editFinanceGroup, GroupGlyph;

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
  final VoidCallback? onPosted;
  final ValueChanged<Map<String, dynamic>>? onViewSaved;
  final Ledger db;
  final List<Map<String, dynamic>> accounts;
  final List<Map<String, dynamic>> categories;
  final List<Map<String, dynamic>> labels;
  final Map<String, dynamic>? event;
  final bool duplicate;
  final int? payCard;
  final int? initialLabel;
  final int? initialAccount;
  final int? initialCategory;
  final String? initialKind;
  final bool hidden;
  final String Function(String) category;
  final ValueChanged<List<Map<String, dynamic>>>? onLabelsChanged;
  final ValueChanged<List<Map<String, dynamic>>>? onCategoriesChanged;
  const TransactionComposer({
    super.key,
    this.onPosted,
    this.onViewSaved,
    required this.db,
    required this.accounts,
    required this.categories,
    required this.labels,
    required this.category,
    this.onLabelsChanged,
    this.onCategoriesChanged,
    this.event,
    this.duplicate = false,
    this.payCard,
    this.initialLabel,
    this.initialAccount,
    this.initialCategory,
    this.initialKind,
    this.hidden = false,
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
  final FocusNode _amountFocus = FocusNode();
  bool busy = false;
  bool tagsLoading = false;
  bool _saved = false;
  int? _postedId, _postedBalance;
  late List<Map<String, dynamic>> availableLabels, availableCategories;
  String? error;

  AppLocalizations get s => AppLocalizations.of(context);

  @override
  void initState() {
    super.initState();
    availableCategories = List.of(widget.categories);
    availableLabels = List.of(widget.labels);
    final e = widget.event;
    kind = widget.payCard != null
        ? 'transfer'
        : '${e?['kind'] ?? widget.initialKind ?? 'expense'}';
    if (!const ['income', 'expense', 'transfer'].contains(kind)) {
      kind = 'expense';
    }
    final active = widget.accounts.where((a) => a['archived'] == 0).toList();
    final preferred = active.where((a) => a['preferred'] == 1).firstOrNull;
    source =
        e?['source'] as int? ??
        (active.any((a) => a['id'] == widget.initialAccount)
            ? widget.initialAccount
            : null) ??
        preferred?['id'] as int? ??
        active.firstOrNull?['id'] as int?;
    if (widget.payCard != null) {
      source =
          active.where((a) => a['kind'] != 'Credit').firstOrNull?['id'] as int?;
      destination = widget.payCard;
    } else {
      destination = e?['destination'] as int?;
    }
    category = e?['category'] as int? ?? widget.initialCategory;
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
      tagsLoading = true;
      _loadTags();
    } else if (widget.labels.any(
      (label) => label['id'] == widget.initialLabel,
    )) {
      tags.add(widget.initialLabel!);
    }
  }

  Future<void> _loadTags() async {
    try {
      final ids = await widget.db.eventLabels(widget.event!['id'] as int);
      if (!mounted) return;
      setState(() {
        tags
          ..clear()
          ..addAll(ids);
        tagsLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => tagsLoading = false);
    }
  }

  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    _amountFocus.dispose();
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
    for (final c in availableCategories.where(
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

  Future<void> _pickDate() async {
    final day = await _glassCalendar();
    if (day == null || !mounted) return;
    setState(() => date = day);
  }

  Future<void> _pickTime() async {
    final time = await _glassTime();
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

  /// Keeps entered line breaks; a whitespace-only note is stored as empty.
  String get _noteForStorage {
    final text = note.text;
    return text.trim().isEmpty ? '' : text;
  }

  String get _notePreview {
    final oneLine = note.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    return oneLine.length > 60 ? '${oneLine.substring(0, 60)}…' : oneLine;
  }

  Future<void> _save() async {
    // One submission per draft: the busy flag is set before any await.
    if (busy || tagsLoading || _saved) return;
    if (_validation != null) {
      setState(() => error = _validation);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    final int id;
    try {
      final n = parsePaise(amount.text.replaceAll(',', ''));
      if (n <= 0) throw const FormatException();
      if (source == null) throw const FormatException();
      if (kind == 'transfer') {
        if (destination == null || destination == source) {
          throw const FormatException();
        }
        id = await widget.db.post(
          'transfer',
          n,
          source!,
          destination: destination,
          category: category,
          note: _noteForStorage,
          date: date,
          edit: widget.duplicate ? null : widget.event?['id'] as int?,
          labels: tags,
        );
      } else {
        if (category == null) throw const FormatException();
        id = await widget.db.post(
          kind,
          n,
          source!,
          category: category,
          note: _noteForStorage,
          date: date,
          edit: widget.duplicate ? null : widget.event?['id'] as int?,
          labels: tags,
        );
      }
    } catch (_) {
      // The atomic write rolled back. Keep the draft, release the button and
      // show an actionable error; a retry is a fresh write of the same draft.
      if (!mounted) return;
      setState(() {
        busy = false;
        error = s.failed;
      });
      return;
    }
    // Committed: the identity below is the one the ledger returned. A second
    // posting for this draft is never offered, even if the UI below fails.
    _postedId = id;
    widget.onPosted?.call();
    if (!mounted) return;
    _postedBalance = null;
    try {
      final balances = await widget.db.accountBalances(DateTime.now());
      _postedBalance =
          balances.where((a) => a['id'] == source).firstOrNull?['balance']
              as int?;
    } catch (_) {
      // The receipt keeps its optional balance blank; the commit stands.
    }
    if (!mounted) return;
    setState(() => _saved = true);
  }

  @override
  Widget build(BuildContext context) => _glassBuild(context);

  // ------------------------------------------------------- glass (046-051)
  String get _composerTitle => widget.payCard != null
      ? s.payBill
      : widget.event != null && !widget.duplicate
      ? s.editTransaction
      : s.addTransaction;

  String get _saveCaption => widget.event != null && !widget.duplicate
      ? s.saveChanges
      : switch (kind) {
          'income' => s.saveIncome,
          'transfer' => s.saveTransfer,
          _ => s.saveExpense,
        };

  bool get _amountInvalid {
    if (_amountRaw.isEmpty) return false;
    try {
      return parsePaise(_amountRaw) < 1;
    } on FormatException {
      return true;
    }
  }

  bool get _isTransfer => kind == 'transfer';

  int get _modeIndex => kind == 'income' ? 1 : (_isTransfer ? 2 : 0);

  void _selectMode(int index) {
    if (busy || widget.payCard != null) return;
    setState(() {
      kind = const ['expense', 'income', 'transfer'][index];
      category = null;
      destination = null;
      error = null;
      _postedId = _postedBalance = null;
    });
  }

  String get _amountRaw => amount.text.replaceAll(',', '').trim();

  String get _wholeDigits {
    final raw = _amountRaw;
    if (raw.isEmpty) return '0';
    final dot = raw.indexOf('.');
    final whole = dot < 0 ? raw : raw.substring(0, dot);
    return whole.isEmpty ? '0' : whole;
  }

  String get _fractionDigits {
    final raw = _amountRaw;
    final dot = raw.indexOf('.');
    return dot < 0 ? '' : raw.substring(dot + 1);
  }

  String _groupIndian(String digits) {
    if (digits.length <= 3) return digits;
    final last = digits.substring(digits.length - 3);
    final rest = digits.substring(0, digits.length - 3);
    final out = StringBuffer();
    for (var i = 0; i < rest.length; i++) {
      if (i > 0 && (rest.length - i).isEven) out.write(',');
      out.write(rest[i]);
    }
    return '$out,$last';
  }

  String get _spokenAmount {
    if (widget.hidden) return s.amount;
    try {
      return rupees(parsePaise(_amountRaw.isEmpty ? '0' : _amountRaw))
          .replaceAll('₹', '')
          .trim();
    } on FormatException {
      return _amountRaw;
    }
  }

  void _resetGlassDraft() {
    if (busy) return;
    setState(() {
      final e = widget.event;
      if (e != null && !widget.duplicate) {
        amount.text = rupees(e['amount'] as int)
            .replaceAll(RegExp('[-−₹,]'), '');
        note.text = '${e['note'] ?? ''}';
        category = e['category'] as int?;
        source = e['source'] as int?;
        destination = e['destination'] as int?;
        date = DateTime.fromMillisecondsSinceEpoch(e['stamp'] as int);
      } else {
        amount.clear();
        note.clear();
        tags.clear();
        category = null;
        date = DateTime.now();
      }
      error = null;
      _postedId = _postedBalance = null;
    });
  }

  static const _categorySymbols = <String, GlassSymbol>{
    'Food & Dining': GlassSymbol.food,
    'Transport': GlassSymbol.travel,
    'Shopping': GlassSymbol.shopping,
    'Groceries': GlassSymbol.groceries,
    'Rent': GlassSymbol.rent,
    'Bills & Utilities': GlassSymbol.bills,
    'Education': GlassSymbol.study,
    'Health': GlassSymbol.health,
    'Entertainment': GlassSymbol.fun,
    'Travel': GlassSymbol.travel,
    'Subscriptions': GlassSymbol.bills,
    'Loan Interest': GlassSymbol.interest,
    'Other Expenses': GlassSymbol.other,
    'Salary': GlassSymbol.salary,
    'Freelancing': GlassSymbol.freelance,
    'Business': GlassSymbol.personal,
    'Allowance': GlassSymbol.gifts,
    'Gifts': GlassSymbol.gifts,
    'Interest': GlassSymbol.interest,
    'Other Income': GlassSymbol.refund,
  };

  String _accountName(int? id) =>
      (widget.accounts.where((a) => a['id'] == id).firstOrNull?['name']
          as String?) ??
      s.account;

  Future<void> _pickAccount({bool toAccount = false}) async {
    final entries = _accountOptions.entries
        .where((e) => !toAccount || e.key != source)
        .toList();
    final picked = await showPaisaroSheet<int>(
      context: context,
      dragHandle: false,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(),
      builder: (ctx) => SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.sizeOf(ctx).height * .62,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 12, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        toAccount ? s.destination : s.account,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: s.close,
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                  child: GlassGroup(
                    composer: true,
                    children: [
                      for (final entry in entries)
                        GlassCell(
                          title: entry.value,
                          subtitle:
                              (widget.accounts
                                      .where((a) => a['id'] == entry.key)
                                      .firstOrNull?['kind']
                                  as String?) ??
                              '',
                          icon: 'g9ae5c2526',
                          selected:
                              (toAccount ? destination : source) == entry.key,
                          value: _balanceOf(entry.key) == null
                              ? null
                              : widget.hidden
                              ? '••••'
                              : rupees(_balanceOf(entry.key)!),
                          onTap: () => Navigator.pop(ctx, entry.key),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (toAccount) {
        destination = picked;
      } else {
        source = picked;
        if (destination == picked) destination = null;
      }
      error = null;
    });
  }

  Future<void> _pickCategory() async {
    final options = _categoryOptions;
    final rows = availableCategories
        .where((c) => options.containsKey(c['id']))
        .toList();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final picked = await showPaisaroSheet<int>(
      context: context,
      dragHandle: false,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          var query = '';
          final filtered = rows
              .where(
                (c) =>
                    query.isEmpty ||
                    widget
                        .category(c['name'] as String)
                        .toLowerCase()
                        .contains(query.toLowerCase()),
              )
              .toList();
          final scheme = Theme.of(ctx).colorScheme;
          final content = SafeArea(
            top: false,
            child: SizedBox(
              height: MediaQuery.sizeOf(ctx).height * .72,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 12, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.category,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: s.close,
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded, size: 20),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                    child: TextField(
                      onChanged: (v) => setSheet(() => query = v),
                      decoration: InputDecoration(
                        hintText: s.search,
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        filled: true,
                        fillColor: dark
                            ? const Color(0x33101018)
                            : scheme.surfaceContainerHighest,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(26),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: Text(
                              s.noMatches,
                              style: TextStyle(color: scheme.onSurfaceVariant),
                            ),
                          )
                        : GridView.builder(
                            padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 4,
                                  mainAxisExtent: 104,
                                  crossAxisSpacing: 4,
                                  mainAxisSpacing: 8,
                                ),
                            itemCount: filtered.length,
                            itemBuilder: (ctx, i) {
                              final c = filtered[i];
                              final selected = category == c['id'];
                              final tint = c['tint'] == null
                                  ? Brand.categoryPalette[((c['color']
                                                as int?) ??
                                            0)
                                        .clamp(0, 4)]
                                  : Color(c['tint'] as int);
                              final name = widget.category(c['name'] as String);
                              return Semantics(
                                button: true,
                                selected: selected,
                                label: name,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () =>
                                      Navigator.pop(ctx, c['id'] as int),
                                  child: Column(
                                    children: [
                                      Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          Container(
                                            width: 53,
                                            height: 53,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: dark
                                                  ? Colors.white.withValues(
                                                      alpha: .06,
                                                    )
                                                  : scheme
                                                        .surfaceContainerHighest,
                                              border: Border.all(
                                                color: selected
                                                    ? tint
                                                    : (dark
                                                          ? Colors.white24
                                                          : scheme
                                                                .outlineVariant),
                                                width: selected ? 2 : 1,
                                              ),
                                            ),
                                            child: Center(
                                              child: CategoryGlyph(
                                                c['name'] as String,
                                                artwork:
                                                    c['artwork'] as String?,
                                                symbol: c['symbol'] as int?,
                                                tintOverride: tint,
                                                size: 28,
                                              ),
                                            ),
                                          ),
                                          if (selected)
                                            Positioned(
                                              right: -2,
                                              bottom: -2,
                                              child: Container(
                                                width: 16,
                                                height: 16,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: Colors.white,
                                                  border: Border.all(
                                                    color: dark
                                                        ? const Color(
                                                            0xFF0B0D17,
                                                          )
                                                        : scheme.surface,
                                                  ),
                                                ),
                                                child: const Icon(
                                                  Icons.check,
                                                  size: 11,
                                                  color: Colors.black,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        name,
                                        maxLines: 2,
                                        textAlign: TextAlign.center,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          height: 1.15,
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: dark
                                              ? Colors.white
                                              : scheme.onSurface,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: dark
                          ? GlassAction(
                              text: s.addCategory,
                              leading: const GlassGlyph('gf80df6988', size: 18),
                              onPressed: () => _addCategoryFromPicker(ctx),
                            )
                          : FilledButton.tonalIcon(
                              onPressed: () => _addCategoryFromPicker(ctx),
                              icon: const Icon(Icons.add),
                              label: Text(s.addCategory),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
          return dark ? GlassCanvas(composer: true, child: content) : content;
        },
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        category = picked;
        error = null;
      });
    }
  }

  Future<void> _addCategoryFromPicker(BuildContext sheetContext) async {
    final id = await editFinanceGroup(context, widget.db, categoryKind: kind);
    if (id == null || !mounted) return;
    final fresh = await widget.db.rows('SELECT * FROM categories ORDER BY id');
    if (!mounted) return;
    widget.onCategoriesChanged?.call(fresh);
    setState(() {
      availableCategories = fresh;
      category = id;
    });
    if (sheetContext.mounted) Navigator.pop(sheetContext);
  }

  Future<void> _pickLabels() async {
    await showPaisaroSheet<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(s.labels, style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 10),
                Flexible(
                  child: SingleChildScrollView(
                    child: GlassGroup(
                      children: [
                        for (final label in availableLabels)
                          GlassCell(
                            title: label['name'] as String,
                            icon: 'g56633631b',
                            value: tags.contains(label['id']) ? '✓' : null,
                            onTap: busy
                                ? null
                                : () {
                                    final id = label['id'] as int;
                                    if (tags.contains(id)) {
                                      setSheet(() => tags.remove(id));
                                    } else if (tags.length < 5) {
                                      setSheet(() => tags.add(id));
                                    }
                                    setState(() {});
                                  },
                          ),
                        GlassCell(
                          title: s.addLabel,
                          icon: 'gf80df6988',
                          onTap: busy
                              ? null
                              : () async {
                                  final id = await editFinanceGroup(
                                    context,
                                    widget.db,
                                  );
                                  if (id == null || !mounted) return;
                                  final rows = await widget.db.rows(
                                    'SELECT * FROM labels ORDER BY name',
                                  );
                                  if (!mounted) return;
                                  widget.onLabelsChanged?.call(rows);
                                  setSheet(() {
                                    availableLabels = rows;
                                    tags.add(id);
                                  });
                                  setState(() {});
                                },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _editNote() async {
    final value = await _glassNote();
    if (value != null && mounted) setState(() => note.text = value);
  }

  Widget _glassCategoryPanel() {
    final all = <GlassCategory>[
      for (final c in availableCategories.where(
        (c) => _categoryOptions.containsKey(c['id']),
      ))
        GlassCategory(
          '${c['id']}',
          widget.category(c['name'] as String),
          _categorySymbols[c['name']] ?? GlassSymbol.other,
          customIcon: c['artwork'] == null
              ? null
              : GroupGlyph(
                  artwork: c['artwork'],
                  icon: Icons.category_outlined,
                  color: c['tint'] == null
                      ? Brand.categoryPalette[((c['color'] as int?) ?? 0).clamp(
                          0,
                          4,
                        )]
                      : Color(c['tint'] as int),
                  size: 51,
                ),
        ),
    ];
    // The strip always shows every available category. Selection only moves
    // the check mark, so a newly created category never disappears when
    // another one is tapped, and an older query cannot drop it.
    return GlassCategories(
      title: s.category,
      viewAll: s.viewAll,
      selectedId: category == null ? null : '$category',
      items: all,
      onSelect: busy
          ? (_) {}
          : (id) => setState(() {
              category = int.tryParse(id);
              error = null;
            }),
      onViewAll: busy ? () {} : _pickCategory,
    );
  }

  int? _balanceOf(int? id) =>
      widget.accounts.where((a) => a['id'] == id).firstOrNull?['balance']
          as int?;

  String _accountWithBalance(int? id) {
    final balance = _balanceOf(id);
    final label = _accountName(id);
    if (balance == null) return label;
    return '$label · ${widget.hidden ? '••••' : rupees(balance)}';
  }

  void _swapTransfer() {
    if (source == null || destination == null) return;
    setState(() {
      final held = source;
      source = destination;
      destination = held;
      error = null;
    });
  }

  Widget _glassTransferPanel() => GlassGroup(
    composer: true,
    children: [
      GlassCell(
        title: s.account,
        icon: 'g9ae5c2526',
        value: _accountWithBalance(source),
        onTap: busy ? null : () => _pickAccount(),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Align(
          alignment: Alignment.center,
          child: GlassTap(
            label: s.swapAccounts,
            onTap: busy ? null : _swapTransfer,
            child: GlassPanel(
              light: true,
              radius: 18,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.swap_vert_rounded, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    s.swapAccounts,
                    style: glassText(12, family: 'DM', weight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      GlassCell(
        title: s.destination,
        icon: 'g9ae5c2526',
        value: _accountWithBalance(destination),
        onTap: busy ? null : () => _pickAccount(toAccount: true),
      ),
    ],
  );

  Widget _glassDetails() => GlassGroup(
    composer: true,
    children: [
      GlassCell(
        title: s.fromAccount,
        icon: 'g9ae5c2526',
        value: _accountName(source),
        compact: true,
        onTap: busy ? null : () => _pickAccount(),
      ),
      GlassCell(
        title: s.date,
        icon: 'g6268583ae',
        value: MaterialLocalizations.of(context).formatMediumDate(date),
        compact: true,
        onTap: busy ? null : _pickDate,
      ),
      GlassCell(
        title: s.time,
        icon: 'gb8c6c2899',
        value: MaterialLocalizations.of(context)
            .formatTimeOfDay(TimeOfDay.fromDateTime(date)),
        compact: true,
        onTap: busy ? null : _pickTime,
      ),
      GlassCell(
        title: s.note,
        icon: 'g85f05d1a0',
        value: _notePreview.isEmpty ? s.addNote : _notePreview,
        compact: true,
        onTap: busy ? null : _editNote,
      ),
    ],
  );

  Widget _glassLabelAction() {
    final names = availableLabels
        .where((label) => tags.contains(label['id']))
        .map((label) => label['name'] as String)
        .toList();
    final caption = tags.isEmpty
        ? s.addLabel
        : names.isEmpty
        ? '${s.labels} · ${tags.length}'
        : names.length > 2
        ? '${names.take(2).join(' · ')} +${names.length - 2}'
        : names.join(' · ');
    return Align(
      widthFactor: 1,
      alignment: Alignment.centerLeft,
      child: GlassTap(
        label: s.labels,
        onTap: busy ? null : _pickLabels,
        child: GlassPanel(
          light: true,
          radius: 24,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const GlassGlyph('g56633631b', size: 18),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  caption,
                  overflow: TextOverflow.ellipsis,
                  style: glassText(13, family: 'DM', weight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 6),
              const GlassGlyph('gf80df6988', size: 16),
            ],
          ),
        ),
      ),
    );
  }

  String _eventTypeLabel(String value) => switch (value) {
    'income' => s.income,
    'expense' => s.expense,
    'transfer' => s.transfer,
    'emi' => s.emi,
    'lend' => s.lent,
    'borrow' => s.borrowed,
    'received' || 'repaid' => s.repayment,
    _ => s.transfer,
  };

  Future<void> _viewSaved() async {
    final row = await widget.db.eventById(_postedId!);
    if (row == null || !mounted) return;
    if (widget.onViewSaved != null) {
      widget.onViewSaved!(row);
      Navigator.pop(context, true);
      return;
    }
    await showPaisaroSheet<String>(
      context: context,
      dragHandle: false,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(),
      builder: (_) => TransactionDetailsSheet(
        row: row,
        amount: widget.hidden ? '••••' : rupees(row['amount'] as int),
        labels: const [],
        category: widget.category,
        eventType: _eventTypeLabel,
      ),
    );
  }

  Widget _glassSuccess(BuildContext context) {
    final heading = category == null
        ? _eventTypeLabel(kind)
        : widget.category(
            availableCategories
                        .where((c) => c['id'] == category)
                        .firstOrNull?['name']
                    as String? ??
                '',
          );
    final (whole, fraction) = (
      widget.hidden ? '••••' : _groupIndian(_wholeDigits),
      widget.hidden
          ? ''
          : '.${_fractionDigits.isEmpty ? '00' : _fractionDigits.padRight(2, '0')}',
    );
    final result = _postedBalance;
    return GlassCanvas(
      composer: true,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Row(
                  children: [
                    GlassTap(
                      label: s.backToHome,
                      onTap: () => Navigator.pop(context, true),
                      child: GlassPanel(
                        radius: 22,
                        light: true,
                        padding: const EdgeInsets.all(9),
                        child: const Icon(Icons.arrow_back_rounded, size: 22),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        s.transactionSaved,
                        textAlign: TextAlign.center,
                        style: glassText(
                          19,
                          weight: FontWeight.w600,
                          spacing: -.45,
                        ),
                      ),
                    ),
                    const SizedBox(width: 40),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: 18),
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 154,
                            height: 154,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white12),
                            ),
                          ),
                          Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white12),
                            ),
                          ),
                          GlassPanel(
                            filled: true,
                            radius: 52,
                            padding: EdgeInsets.zero,
                            child: const SizedBox.square(
                              dimension: 92,
                              child: Icon(
                                Icons.check_rounded,
                                size: 44,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        children: [
                          GlassAmount(
                            whole: whole,
                            fraction: fraction,
                            spoken: _spokenAmount,
                            symbol: widget.hidden ? '' : '₹',
                          ),
                          Text(
                            s.recorded,
                            style: glassText(
                              16,
                              family: 'Inter',
                              color: const Color(0xFFB9B3BE),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$heading · ${_accountName(source)}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: glassText(
                          13,
                          family: 'Inter',
                          color: const Color(0xFFB9B3BE),
                        ),
                      ),
                      const SizedBox(height: 18),
                      GlassPanel(
                        light: true,
                        radius: 23,
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            if (note.text.trim().isNotEmpty)
                              GlassCell(
                                title: s.note,
                                icon: 'g85f05d1a0',
                                value: _notePreview,
                                compact: true,
                              ),
                            GlassCell(
                              title: s.date,
                              icon: 'g6268583ae',
                              value:
                                  '${MaterialLocalizations.of(context).formatMediumDate(date)} · '
                                  '${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(date))}',
                              compact: true,
                            ),
                            if (result != null)
                              GlassCell(
                                title: s.account,
                                icon: 'g9ae5c2526',
                                value: widget.hidden ? '••••' : rupees(result),
                                compact: true,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      GlassGroup(
                        composer: true,
                        children: [
                          GlassCell(
                            title: s.viewTransaction,
                            icon: 'g2be51ad64',
                            onTap: _viewSaved,
                          ),
                          GlassCell(
                            title: s.addAnother,
                            icon: 'gf80df6988',
                            onTap: () {
                              setState(() {
                                _saved = false;
                                busy = false;
                                _postedId = _postedBalance = null;
                              });
                              _resetGlassDraft();
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GlassAction(
                text: s.backToHome,
                onPressed: () => Navigator.pop(context, true),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<DateTime?> _glassCalendar() {
    var month = DateTime(date.year, date.month);
    var selected = DateTime(date.year, date.month, date.day);
    return showPaisaroSheet<DateTime>(
      context: context,
      dragHandle: false,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final local = MaterialLocalizations.of(ctx);
          final first = DateTime(month.year, month.month, 1);
          final days = DateTime(month.year, month.month + 1, 0).day;
          final leading = first.weekday % 7;
          final cells = ((leading + days) / 7).ceil() * 7;
          void pick(DateTime value) => setSheet(() {
            selected = value;
            month = DateTime(value.year, value.month);
          });
          return GlassCanvas(
            composer: true,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        GlassTap(
                          label: s.close,
                          onTap: () => Navigator.pop(ctx),
                          child: GlassPanel(
                            radius: 22,
                            light: true,
                            padding: const EdgeInsets.all(9),
                            child: const Icon(
                              Icons.arrow_back_rounded,
                              size: 22,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            s.chooseDate,
                            textAlign: TextAlign.center,
                            style: glassText(
                              19,
                              weight: FontWeight.w600,
                              spacing: -.45,
                            ),
                          ),
                        ),
                        const SizedBox(width: 40),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            GlassPanel(
                              light: true,
                              radius: 23,
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                children: [
                                  Text(
                                    local.formatFullDate(selected),
                                    textAlign: TextAlign.center,
                                    style: glassText(
                                      20,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      IconButton(
                                        tooltip: s.previous,
                                        onPressed: () => setSheet(
                                          () => month = DateTime(
                                            month.year,
                                            month.month - 1,
                                          ),
                                        ),
                                        icon: const Icon(Icons.chevron_left),
                                      ),
                                      Expanded(
                                        child: Text(
                                          local.formatMonthYear(month),
                                          textAlign: TextAlign.center,
                                          style: glassText(14, family: 'Inter'),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: s.next,
                                        onPressed: () => setSheet(
                                          () => month = DateTime(
                                            month.year,
                                            month.month + 1,
                                          ),
                                        ),
                                        icon: const Icon(Icons.chevron_right),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      for (final label in local.narrowWeekdays)
                                        Expanded(
                                          child: Text(
                                            label,
                                            textAlign: TextAlign.center,
                                            style: glassText(
                                              11,
                                              color: const Color(0xFFB9B3BE),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  GridView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: cells,
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: 7,
                                          mainAxisExtent: 38,
                                        ),
                                    itemBuilder: (_, i) {
                                      final day = i - leading + 1;
                                      if (day < 1 || day > days) {
                                        return const SizedBox.shrink();
                                      }
                                      final value = DateTime(
                                        month.year,
                                        month.month,
                                        day,
                                      );
                                      final chosen = value == selected;
                                      return GlassTap(
                                        label: local.formatMediumDate(value),
                                        selected: chosen,
                                        onTap: () => pick(value),
                                        child: Container(
                                          margin: const EdgeInsets.all(2),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: chosen
                                                ? GlassScope.of(ctx).skin.accent
                                                : null,
                                          ),
                                          child: Center(
                                            child: Text(
                                              '$day',
                                              style: glassText(
                                                13,
                                                weight: chosen
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: GlassTap(
                                    onTap: () => pick(DateTime.now()),
                                    child: GlassPanel(
                                      light: true,
                                      radius: 22,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 9,
                                      ),
                                      child: Text(
                                        s.today,
                                        textAlign: TextAlign.center,
                                        style: glassText(13, family: 'DM'),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: GlassTap(
                                    onTap: () => pick(
                                      DateTime.now().subtract(
                                        const Duration(days: 1),
                                      ),
                                    ),
                                    child: GlassPanel(
                                      light: true,
                                      radius: 22,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 9,
                                      ),
                                      child: Text(
                                        s.yesterday,
                                        textAlign: TextAlign.center,
                                        style: glassText(13, family: 'DM'),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GlassAction(
                      text: s.chooseDate,
                      onPressed: () => Navigator.pop(
                        ctx,
                        DateTime(
                          selected.year,
                          selected.month,
                          selected.day,
                          date.hour,
                          date.minute,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<TimeOfDay?> _glassTime() {
    var hour = date.hour, minute = date.minute;
    return showPaisaroSheet<TimeOfDay>(
      context: context,
      dragHandle: false,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final value = TimeOfDay(hour: hour, minute: minute);
          final pm = hour >= 12;
          Widget unit(
            String label,
            String shown,
            VoidCallback up,
            VoidCallback down,
          ) => Expanded(
            child: Column(
              children: [
                IconButton(
                  onPressed: up,
                  icon: const Icon(Icons.keyboard_arrow_up_rounded),
                ),
                Text(shown, style: glassText(40, family: 'Sora')),
                Text(
                  label,
                  style: glassText(
                    12,
                    family: 'Inter',
                    color: const Color(0xFFB9B3BE),
                  ),
                ),
                IconButton(
                  onPressed: down,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded),
                ),
              ],
            ),
          );
          return GlassCanvas(
            composer: true,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        GlassTap(
                          label: s.close,
                          onTap: () => Navigator.pop(ctx),
                          child: GlassPanel(
                            radius: 22,
                            light: true,
                            padding: const EdgeInsets.all(9),
                            child: const Icon(
                              Icons.arrow_back_rounded,
                              size: 22,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            s.chooseTime,
                            textAlign: TextAlign.center,
                            style: glassText(
                              19,
                              weight: FontWeight.w600,
                              spacing: -.45,
                            ),
                          ),
                        ),
                        const SizedBox(width: 40),
                      ],
                    ),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 150,
                                height: 150,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white12),
                                  gradient: RadialGradient(
                                    colors: [
                                      GlassScope.of(context).skin.accent
                                          .withValues(alpha: .55),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    value.format(ctx),
                                    style: glassText(34, family: 'Sora'),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              GlassPanel(
                                light: true,
                                radius: 23,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                child: Row(
                                  children: [
                                    unit(
                                      s.hours,
                                      '${hour % 12 == 0 ? 12 : hour % 12}',
                                      () => setSheet(
                                        () => hour = (hour + 1) % 24,
                                      ),
                                      () => setSheet(
                                        () => hour = (hour + 23) % 24,
                                      ),
                                    ),
                                    Container(
                                      width: 1,
                                      height: 70,
                                      color: Colors.white12,
                                    ),
                                    unit(
                                      s.minutes,
                                      '$minute'.padLeft(2, '0'),
                                      () => setSheet(
                                        () => minute = (minute + 1) % 60,
                                      ),
                                      () => setSheet(
                                        () => minute = (minute + 59) % 60,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  for (final isPm in [false, true])
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      child: GlassTap(
                                        label: isPm ? 'PM' : 'AM',
                                        selected: pm == isPm,
                                        onTap: () => setSheet(() {
                                          if (pm != isPm) {
                                            hour = (hour + 12) % 24;
                                          }
                                        }),
                                        child: GlassPanel(
                                          light: true,
                                          filled: pm == isPm,
                                          radius: 22,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 18,
                                            vertical: 8,
                                          ),
                                          child: Text(
                                            isPm ? 'PM' : 'AM',
                                            style: glassText(
                                              13,
                                              family: 'DM',
                                              weight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GlassAction(
                      text: s.setTime,
                      onPressed: () => Navigator.pop(
                        ctx,
                        TimeOfDay(hour: hour, minute: minute),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<String?> _glassNote() => showPaisaroSheet<String>(
    context: context,
    dragHandle: false,
    backgroundColor: Colors.transparent,
    shape: const RoundedRectangleBorder(),
    builder: (_) => _NoteEditor(
      initial: note.text,
      category: widget.category(
        availableCategories
                    .where((c) => c['id'] == category)
                    .firstOrNull?['name']
                as String? ??
            '',
      ),
      amount: widget.hidden ? '••••' : rupees(parsePaiseSafe(_amountRaw)),
    ),
  );

  int parsePaiseSafe(String raw) {
    try {
      return parsePaise(raw.isEmpty ? '0' : raw);
    } on FormatException {
      return 0;
    }
  }

  Widget _glassBuild(BuildContext context) {
    if (_saved) return _glassSuccess(context);
    final skin = GlassScope.of(context).skin;
    final insets = MediaQuery.viewInsetsOf(context).bottom;
    final shownError = error ?? (busy || _amountInvalid ? null : _validation);
    return PopScope(
      // Back hides the phone keyboard first and keeps the draft.
      canPop: insets == 0 && !busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && insets > 0) FocusScope.of(context).unfocus();
      },
      child: Padding(
        padding: EdgeInsets.only(bottom: insets),
        child: GlassComposer(
          title: widget.payCard != null ? s.payBill : _composerTitle,
          closeLabel: s.close,
          resetLabel: s.reset,
          onClose: () {
            if (busy) return;
            Navigator.pop(context);
          },
          onReset: _resetGlassDraft,
          onEditAmount: busy ? () {} : _amountFocus.requestFocus,
          modes: GlassModes(
            labels: [s.expense, s.income, s.transfer],
            active: _modeIndex,
            enabled: !busy && widget.payCard == null,
            onSelect: _selectMode,
          ),
          amountLabel: _amountInvalid ? s.enterValidAmount : s.amountInInr,
          // The owner chose the phone keyboard for amounts. The rupee symbol is
          // a decoration prefix, never part of the editable digits, and the
          // controller keeps plain digits with at most two paise places.
          amount: TextField(
            key: const ValueKey('transaction-amount'),
            controller: amount,
            focusNode: _amountFocus,
            enabled: !busy,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            textAlign: TextAlign.center,
            inputFormatters: const [_PaiseInputFormatter()],
            onChanged: (_) => setState(() => error = null),
            onSubmitted: (_) => _amountFocus.unfocus(),
            enableSuggestions: false,
            autocorrect: false,
            obscureText: widget.hidden,
            cursorColor: skin.accent,
            style: glassText(
              46,
              family: 'Sora',
              weight: FontWeight.w600,
              spacing: -2.6,
            ).copyWith(height: 1.2),
            decoration: GlassInputDecoration(
              isCollapsed: true,
              hintText: '0.00',
              hintStyle: glassText(
                46,
                family: 'Sora',
                weight: FontWeight.w600,
                color: GlassScope.of(context).mutedInk,
              ),
              prefixText: widget.hidden ? null : '₹ ',
              prefixStyle: glassText(28, family: 'Inter', spacing: 0),
            ),
          ),
          mainPanel: _isTransfer
              ? _glassTransferPanel()
              : _glassCategoryPanel(),
          details: _glassDetails(),
          labelAction: widget.payCard != null ? null : _glassLabelAction(),
          error: shownError == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 16,
                        color: Color(0xFFFF8797),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          shownError,
                          style: glassText(
                            12.5,
                            color: const Color(0xFFFF8797),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
          action: GlassAction(
            text: _saveCaption,
            busy: busy,
            leading: const GlassGlyph('g34fcf2b4f', size: 20),
            onPressed: busy || tagsLoading || _validation != null
                ? null
                : _save,
          ),
        ),
      ),
    );
  }
}

/// Digits with one decimal point and at most two paise places, grouped in the
/// Indian style. It never rounds or converts via floating point, and it maps
/// the selection by digit count so paste, backspace and editing stay sane.
class _PaiseInputFormatter extends TextInputFormatter {
  const _PaiseInputFormatter();

  static String _group(String raw) {
    final dot = raw.indexOf('.');
    final whole = dot < 0 ? raw : raw.substring(0, dot);
    final rest = dot < 0 ? '' : raw.substring(dot);
    if (whole.length <= 3) return '$whole$rest';
    final last = whole.substring(whole.length - 3);
    final head = whole.substring(0, whole.length - 3);
    final out = StringBuffer();
    for (var i = 0; i < head.length; i++) {
      if (i > 0 && (head.length - i).isEven) out.write(',');
      out.write(head[i]);
    }
    return '$out,$last$rest';
  }

  static int _digitsBefore(String text, int offset) => text
      .substring(0, offset.clamp(0, text.length))
      .replaceAll(RegExp(r'[^0-9.]'), '')
      .length;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text.replaceAll(',', '');
    if (!RegExp(r'^\d*\.?\d*$').hasMatch(raw)) return oldValue;
    final dot = raw.indexOf('.');
    if (dot >= 0 && raw.length - dot - 1 > 2) return oldValue;
    if (raw.length > 12 && (dot < 0 || dot > 12)) return oldValue;
    if ((dot < 0 ? raw.length : dot) > 12) return oldValue;
    final grouped = _group(raw);
    final wanted = _digitsBefore(newValue.text, newValue.selection.end);
    var seen = 0, offset = grouped.length;
    for (var i = 0; i < grouped.length; i++) {
      if (RegExp(r'[0-9.]').hasMatch(grouped[i])) seen++;
      if (seen == wanted) {
        offset = i + 1;
        break;
      }
    }
    return TextEditingValue(
      text: grouped,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}

/// The note sheet owns its controller for the whole route lifetime, including
/// the closing animation. Disposing it as soon as the sheet future resolved
/// left a disposed editable running its post-frame caret callbacks.
class _NoteEditor extends StatefulWidget {
  const _NoteEditor({
    required this.initial,
    required this.category,
    required this.amount,
  });
  final String initial, category, amount;
  @override
  State<_NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<_NoteEditor> {
  late final TextEditingController controller;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final scope = GlassScope.of(context);
    return GlassCanvas(
      composer: true,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            16 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  GlassTap(
                    label: s.close,
                    onTap: () => Navigator.pop(context),
                    child: GlassPanel(
                      radius: 22,
                      light: true,
                      padding: const EdgeInsets.all(9),
                      child: const Icon(Icons.arrow_back_rounded, size: 22),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      s.note,
                      textAlign: TextAlign.center,
                      style: glassText(
                        19,
                        weight: FontWeight.w600,
                        spacing: -.45,
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
              const SizedBox(height: 10),
              GlassPanel(
                light: true,
                radius: 23,
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: glassText(14, weight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      widget.amount,
                      style: glassText(15, weight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * .45,
                  ),
                  child: GlassPanel(
                    light: true,
                    radius: 23,
                    padding: const EdgeInsets.all(14),
                    child: TextField(
                      controller: controller,
                      autofocus: true,
                      // One compact line that grows with the text and then
                      // scrolls internally; Enter always inserts a newline.
                      minLines: 1,
                      maxLines: null,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      textCapitalization: TextCapitalization.sentences,
                      style: glassText(15, family: 'DM'),
                      decoration: GlassInputDecoration(
                        hintText: s.noteOptional,
                        hintStyle: glassText(
                          14,
                          family: 'DM',
                          color: scope.mutedInk,
                        ),
                        isCollapsed: true,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GlassAction(
                text: s.saveNote,
                onPressed: () => Navigator.pop(context, controller.text),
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
  final Map<String, dynamic>? card;
  final String? initialKind;
  final bool linkMode;
  final bool hidden;
  const AccountComposer({
    super.key,
    required this.db,
    required this.accounts,
    this.row,
    this.card,
    this.initialKind,
    this.linkMode = false,
    this.hidden = false,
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
    final card = widget.card;
    if (card != null) {
      limit.text = rupees(card['credit_limit'] as int)
          .replaceAll(RegExp('[₹,]'), '');
      cycle.text = '${card['cycle']}';
      due.text = '${card['due']}';
    }
    if (row == null) {
      kind = widget.initialKind ?? (widget.linkMode ? 'UPI' : 'Bank');
      color = Ledger.defaultAccountColor(kind);
      icon = switch (kind) {
        'Cash' || 'UPI' => 4,
        'Debit' || 'Credit' => 2,
        'Wallet' => 1,
        'Savings' => 3,
        _ => 0,
      };
    }
    if (bank != 0 &&
        !widget.accounts.any(
          (a) => a['id'] == bank && a['kind'] == 'Bank' && a['archived'] == 0,
        )) {
      bank = 0;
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
        final credit = kind == 'Credit';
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
          creditLimit: credit ? parsePaise(limit.text) : null,
          cycle: credit ? int.parse(cycle.text) : null,
          due: credit ? int.parse(due.text) : null,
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

  void _selectKind(String value) {
    setState(() {
      kind = value;
      if (!customColor) color = Ledger.defaultAccountColor(value);
      bank = 0;
      icon = switch (value) {
        'Cash' || 'UPI' => 4,
        'Debit' || 'Credit' => 2,
        'Wallet' => 1,
        'Savings' => 3,
        _ => 0,
      };
    });
  }

  String _kindLabel(String value) => switch (value) {
    'Bank' => s.bank,
    'Cash' => s.cash,
    'Wallet' => s.wallet,
    'UPI' => s.upi,
    'Debit' => s.debitCard,
    'Savings' => s.savingsAccount,
    _ => s.creditCard,
  };

  Widget _field({
    Key? key,
    required TextEditingController controller,
    required String label,
    String? prefix,
    String? helper,
    bool enabled = true,
    int? maxLength,
    TextInputType? keyboard,
    ValueChanged<String>? onChanged,
  }) => GlassPanel(
    light: true,
    radius: 18,
    padding: const EdgeInsets.fromLTRB(14, 5, 14, 5),
    child: TextField(
      key: key,
      controller: controller,
      enabled: enabled,
      maxLength: maxLength,
      keyboardType: keyboard,
      onChanged: onChanged,
      style: accountText(15, weight: FontWeight.w500, spacing: -.2),
      decoration: InputDecoration(
        labelText: label,
        prefixText: prefix,
        helperText: helper,
        helperMaxLines: 3,
        counterText: '',
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 9),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        labelStyle: accountMuted(context, 12.5),
        floatingLabelStyle: accountMuted(context, 12.5),
        prefixStyle: accountMuted(context, 15),
        helperStyle: accountMuted(context, 11.5),
      ),
    ),
  );

  Widget _typeField() => GlassPanel(
    light: true,
    radius: 18,
    padding: const EdgeInsets.fromLTRB(14, 5, 8, 5),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Type', style: accountMuted(context, 12.5)),
              const SizedBox(height: 4),
              DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: kind,
                  isExpanded: true,
                  isDense: true,
                  dropdownColor: accountSkin(context).paper,
                  icon: const SizedBox.shrink(),
                  style: accountText(15, weight: FontWeight.w500),
                  items: [
                    for (final value in const [
                      'Bank',
                      'Savings',
                      'Cash',
                      'Wallet',
                      'UPI',
                      'Debit',
                      'Credit',
                    ])
                      DropdownMenuItem(
                        value: value,
                        child: Text(_kindLabel(value)),
                      ),
                  ],
                  onChanged: widget.row != null
                      ? null
                      : (value) {
                          if (value != null) _selectKind(value);
                        },
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: GlassGlyph(
              'gf199815ba',
              size: 17,
              color: accountMutedColor(context),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _segment() => GlassPanel(
    light: true,
    radius: 30,
    padding: const EdgeInsets.all(4),
    child: Row(
      children: [
        for (final value in const ['UPI', 'Debit'])
          Expanded(
            child: GestureDetector(
              onTap: () => _selectKind(value),
              child: Container(
                height: 42,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  color: kind == value
                      ? accountSkin(context).accent
                      : Colors.transparent,
                ),
                alignment: Alignment.center,
                child: Text(
                  _kindLabel(value),
                  style: accountText(
                    14,
                    weight: FontWeight.w600,
                    color: kind == value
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

  Widget _switchRow({
    required IconData icon,
    required String title,
    required bool value,
    required ValueChanged<bool>? onChanged,
    Color? tint,
  }) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 58),
    child: Row(
      children: [
        Container(
          width: 37,
          height: 37,
          decoration: BoxDecoration(
            color: (tint ?? accountLink(context)).withValues(alpha: .1),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, size: 20, color: tint ?? accountLink(context)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: accountText(14, weight: FontWeight.w500, spacing: -.2),
          ),
        ),
        Switch(value: value, onChanged: onChanged),
      ],
    ),
  );

  Widget _sectionLabel(String title, {String? trailing}) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 6, 2, 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: accountText(16, weight: FontWeight.w600, spacing: -.45),
          ),
        ),
        if (trailing != null)
          Text(
            trailing,
            style: accountText(12, color: accountLink(context)),
          ),
      ],
    ),
  );

  Widget _glassEditor(BuildContext context) {
    final isCredit = kind == 'Credit';
    final isLink = widget.linkMode;
    final banks = widget.accounts
        .where((a) => a['kind'] == 'Bank' && a['archived'] == 0)
        .toList();
    final linkedBank = banks.where((a) => a['id'] == bank).firstOrNull;
    final title = widget.row != null
        ? (isCredit ? 'Credit card setup' : s.editAccount)
        : isLink
        ? 'Link account'
        : isCredit
        ? 'Credit card setup'
        : s.addAccount;
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: title,
              onBack: busy ? () {} : () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 8, 21, 24),
              children: [
                if (isLink) ...[
                  _segment(),
                  const SizedBox(height: 14),
                  _field(
                    key: const ValueKey('account-name'),
                    controller: name,
                    label: 'Nickname',
                    enabled: !busy,
                  ),
                  const SizedBox(height: 18),
                  _sectionLabel('Balance source'),
                  AccountGroup(
                    children: [
                      for (final b in banks)
                        AccountCell(
                          title: b['name'] as String,
                          subtitle:
                              '•••• ${b['last_four'] ?? ''} · ${widget.hidden ? '••••' : rupees(b['balance'] as int? ?? 0)}',
                          glyph: accountGlyph(b['kind'] as String),
                          tint: accountTint(b['kind'] as String),
                          trailing: bank == b['id']
                              ? GlassGlyph(
                                  'g832266c79',
                                  size: 18,
                                  color: accountLink(context),
                                )
                              : Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: .45,
                                      ),
                                    ),
                                  ),
                                ),
                          onTap: busy
                              ? null
                              : () => setState(() => bank = b['id'] as int),
                        ),
                      AccountCell(
                        title: s.independent,
                        subtitle: 'Use a separate balance',
                        glyph: 'g26e9cbccb',
                        tint: accountTint('Wallet'),
                        trailing: bank == 0
                            ? GlassGlyph(
                                'g832266c79',
                                size: 18,
                                color: accountLink(context),
                              )
                            : Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: .45),
                                  ),
                                ),
                              ),
                        onTap: busy ? null : () => setState(() => bank = 0),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    bank == 0
                        ? 'This account keeps its own balance.'
                        : 'Payments through ${name.text.trim().isEmpty ? _kindLabel(kind) : name.text.trim()} will use the ${linkedBank?['name'] ?? ''} ledger. Its balance will only be counted once.',
                    style: accountMuted(context, 13),
                  ),
                  if (bank == 0) ...[
                    const SizedBox(height: 14),
                    _field(
                      key: const ValueKey('account-opening'),
                      controller: opening,
                      label: s.openingBalance,
                      prefix: '₹ ',
                      enabled: !busy,
                      keyboard: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _field(
                          key: const ValueKey('account-holder'),
                          controller: holder,
                          label: s.accountHolder,
                          enabled: !busy,
                          maxLength: 80,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _field(
                          key: const ValueKey('account-last-four'),
                          controller: lastFour,
                          label: s.lastFourDigits,
                          prefix: '•••• ',
                          enabled: !busy,
                          maxLength: 4,
                          keyboard: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _field(
                          key: const ValueKey('account-name'),
                          controller: name,
                          label: isCredit ? 'Card name' : s.accountName,
                          enabled: !busy,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: _typeField()),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (isCredit) ...[
                    Row(
                      children: [
                        Expanded(
                          child: _field(
                            controller: limit,
                            label: s.creditLimit,
                            prefix: '₹ ',
                            enabled: !busy,
                            keyboard: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _field(
                            controller: opening,
                            label: s.outstanding,
                            prefix: '₹ ',
                            enabled: !busy && widget.row == null,
                            keyboard: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _field(
                            controller: cycle,
                            label: s.cycleDay,
                            enabled: !busy,
                            keyboard: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _field(
                            controller: due,
                            label: s.dueDay,
                            enabled: !busy,
                            keyboard: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    if (widget.row == null)
                      _field(
                        key: const ValueKey('account-opening'),
                        controller: opening,
                        label: s.openingBalance,
                        prefix: '₹ ',
                        enabled: !busy && bank == 0,
                        helper: bank > 0 ? s.independent : null,
                        keyboard: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      )
                    else ...[
                      GlassPanel(
                        light: true,
                        radius: 18,
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                s.currentBalance,
                                style: accountMuted(context, 12.5),
                              ),
                            ),
                            Text(
                              widget.hidden
                                  ? '••••'
                                  : rupees(widget.row!['balance'] as int? ?? 0),
                              style: accountText(15, weight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      if (bank == 0 && widget.row!['archived'] != 1) ...[
                        const SizedBox(height: 10),
                        _field(
                          key: const ValueKey('account-corrected-balance'),
                          controller: opening,
                          label: s.correctBalance,
                          prefix: '₹ ',
                          enabled: !busy,
                          helper: s.correctBalanceHelp,
                          keyboard: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                        ),
                      ],
                    ],
                    if (kind == 'UPI' || kind == 'Debit') ...[
                      const SizedBox(height: 10),
                      AccountGroup(
                        children: [
                          for (final b in banks)
                            AccountCell(
                              title: b['name'] as String,
                              subtitle: s.linkBank,
                              glyph: accountGlyph(b['kind'] as String),
                              tint: accountTint(b['kind'] as String),
                              trailing: bank == b['id']
                                  ? GlassGlyph(
                                      'g832266c79',
                                      size: 18,
                                      color: accountLink(context),
                                    )
                                  : null,
                              onTap: busy
                                  ? null
                                  : () => setState(() => bank = b['id'] as int),
                            ),
                        ],
                      ),
                    ],
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _field(
                          key: const ValueKey('account-holder'),
                          controller: holder,
                          label: s.accountHolder,
                          enabled: !busy,
                          maxLength: 80,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _field(
                          key: const ValueKey('account-last-four'),
                          controller: lastFour,
                          label: s.lastFourDigits,
                          prefix: '•••• ',
                          enabled: !busy,
                          maxLength: 4,
                          keyboard: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _sectionLabel(
                    isCredit ? 'Card colour' : 'Card colour',
                    trailing: 'Primary',
                  ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (var i = 0; i < accountColors.length; i++)
                        Semantics(
                          button: true,
                          selected: color == i,
                          label: 'Colour ${i + 1}',
                          child: GestureDetector(
                            onTap: busy
                                ? null
                                : () => setState(() {
                                    color = i;
                                    customColor = true;
                                  }),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color.lerp(
                                  accountColors[i],
                                  Colors.white,
                                  .18,
                                ),
                              ),
                              child: color == i
                                  ? Center(
                                      child: GlassGlyph(
                                        'g832266c79',
                                        size: 16,
                                        color: Colors.black.withValues(
                                          alpha: .65,
                                        ),
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _sectionLabel(s.accountIcon),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < AccountCardView.icons.length; i++)
                        Semantics(
                          button: true,
                          selected: icon == i,
                          label: '${s.accountIcon} ${i + 1}',
                          child: GestureDetector(
                            onTap: busy ? null : () => setState(() => icon = i),
                            child: Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: icon == i
                                    ? accountSkin(context).accent
                                    : Colors.white.withValues(alpha: .04),
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(
                                  color: Colors.white.withValues(
                                    alpha: icon == i ? .28 : .1,
                                  ),
                                ),
                              ),
                              child: Icon(
                                AccountCardView.icons[i],
                                size: 25,
                                color: icon == i
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: .75),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                AccountGroup(
                  children: [
                    if (!isLink)
                      _switchRow(
                        icon: Icons.star_outline_rounded,
                        title: s.useDefault,
                        tint: const Color(0xFFF7C47C),
                        value: preferred,
                        onChanged: busy || widget.row?['archived'] == 1
                            ? null
                            : (value) => setState(() => preferred = value),
                      ),
                    if (!isLink)
                      _switchRow(
                        icon: Icons.visibility_off_outlined,
                        title: s.excludeBalance,
                        tint: const Color(0xFFFF8797),
                        value: excluded || bank > 0 || isCredit,
                        onChanged: busy || bank > 0 || isCredit
                            ? null
                            : (value) => setState(() => excluded = value),
                      ),
                  ],
                ),
                if (widget.row != null && !isLink) ...[
                  const SizedBox(height: 10),
                  Text(s.accountLedgerLocked, style: accountMuted(context, 12)),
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
              text: isLink
                  ? 'Save link'
                  : isCredit
                  ? 'Save card'
                  : s.saveAccount,
              leading: const GlassGlyph('g34fcf2b4f', size: 20),
              busy: busy,
              onPressed: _save,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _glassEditor(context);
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

  /// Persists the draft. Returns `null` on success or a user-facing error
  /// message; the sheet stays open with the edits intact on failure.
  final Future<String?> Function(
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
  bool saving = false;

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
    if (saving) return;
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
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final failure = await widget.onSave(
        name.text.trim(),
        archived,
        included,
        preferred,
        icon,
        color,
      );
      if (!mounted) return;
      if (failure != null) {
        setState(() => error = failure);
        return;
      }
      Navigator.pop(context, 'save');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final skin = accountSkin(context);
    final row = widget.row;
    final card = widget.card;
    final balance = row['balance'] as int;
    final debt = (-balance).clamp(0, 1 << 62);
    final creditLimit = card == null ? 0 : card['credit_limit'] as int;
    final available = creditLimit + balance;
    final util = creditLimit > 0 ? (debt / creditLimit).clamp(0.0, 1.0) : 0.0;
    final archived = row['archived'] == 1;
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: s.manageAccount,
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 4, 21, 24),
              children: [
                GlassPanel(
                  light: true,
                  radius: 23,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: accountTint(row['kind'] as String)
                                  .withValues(alpha: .1),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Center(
                              child: GlassGlyph(
                                accountGlyph(row['kind'] as String),
                                size: 24,
                                color: accountTint(row['kind'] as String),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name.text,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: accountText(
                                    17,
                                    weight: FontWeight.w600,
                                    spacing: -.35,
                                  ),
                                ),
                                Text(
                                  '${widget.accountType(row['kind'] as String)}${(row['last_four'] as String? ?? '').isEmpty ? '' : ' · •••• ${row['last_four']}'}',
                                  style: accountMuted(context, 12.5),
                                ),
                              ],
                            ),
                          ),
                          if (row['preferred'] == 1)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: skin.accent.withValues(alpha: .17),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                s.defaultAccount,
                                style: accountText(
                                  11.5,
                                  color: GlassScope.of(context).link,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          widget.money(
                            card != null && balance > 0 ? balance : balance,
                          ),
                          maxLines: 1,
                          style: accountText(
                            35,
                            weight: FontWeight.w600,
                            spacing: -1.8,
                          ),
                        ),
                      ),
                      if (card != null) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: util,
                            minHeight: 5,
                            backgroundColor: Colors.white.withValues(alpha: .1),
                            color: skin.accent,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${widget.money(available)} ${s.availableCredit} · ${s.cycleDay} ${card['cycle']} · ${s.dueDay} ${card['due']}',
                          style: accountMuted(context, 11.5),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                AccountSectionTitle('Account preferences'),
                AccountGroup(
                  children: [
                    AccountCell(
                      title: s.editAccount,
                      glyph: 'ge34180ca8',
                      tint: const Color(0xFFFF8797),
                      onTap: () => Navigator.pop(context, 'editDetails'),
                    ),
                    AccountCell(
                      title: s.defaultAccount,
                      glyph: 'g26e9cbccb',
                      tint: const Color(0xFFF7C47C),
                      trailing: Switch(
                        value: preferred,
                        onChanged: archived
                            ? null
                            : (value) => setState(() => preferred = value),
                      ),
                    ),
                    AccountCell(
                      title: s.excludeBalance,
                      glyph: 'g05f3c3574',
                      tint: const Color(0xFFFF8797),
                      trailing: Switch(
                        value: !included,
                        onChanged: (value) => setState(() => included = !value),
                      ),
                    ),
                    AccountCell(
                      title: s.history,
                      glyph: 'g0cc87882c',
                      tint: const Color(0xFF8DBEFF),
                      onTap: () => Navigator.pop(context, 'history'),
                    ),
                    if (card != null)
                      AccountCell(
                        title: s.payBill,
                        glyph: 'gf9c776e1d',
                        tint: accountTint('Credit'),
                        onTap: debt > 0
                            ? () => Navigator.pop(context, 'pay')
                            : null,
                      ),
                    if (card != null)
                      AccountCell(
                        title: s.paymentHistory,
                        glyph: 'g0cc87882c',
                        tint: const Color(0xFFBCA0FF),
                        onTap: () => Navigator.pop(context, 'payments'),
                      ),
                  ],
                ),
                if (widget.linkedBank != null || widget.linkedCount > 0) ...[
                  const SizedBox(height: 20),
                  AccountSectionTitle('Linked instruments'),
                  AccountGroup(
                    children: [
                      if (widget.linkedBank != null)
                        AccountCell(
                          title: widget.linkedBank!['name'] as String,
                          subtitle: 'Uses the same balance',
                          glyph: accountGlyph(
                            widget.linkedBank!['kind'] as String,
                          ),
                          tint: accountTint(
                            widget.linkedBank!['kind'] as String,
                          ),
                          onTap: () => Navigator.pop(context, 'link'),
                        ),
                      if (widget.linkedCount > 0)
                        AccountCell(
                          title: '${widget.linkedCount} ${s.accounts}',
                          subtitle: 'Uses the same balance',
                          glyph: 'g4aad6a39a',
                          tint: accountTint('UPI'),
                          onTap: () => Navigator.pop(context, 'link'),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 20),
                AccountSectionTitle('Account status'),
                AccountGroup(
                  children: [
                    AccountCell(
                      title: archived ? s.reactivateAccount : s.archive,
                      glyph: 'g26e9cbccb',
                      tint: const Color(0xFFFF8797),
                      onTap: () => Navigator.pop(context, 'archive'),
                    ),
                  ],
                ),
                if (!widget.hasEntries) ...[
                  const SizedBox(height: 12),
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
              text: s.save,
              leading: const GlassGlyph('g34fcf2b4f', size: 20),
              busy: saving,
              onPressed: _save,
            ),
          ),
        ],
      ),
    );
  }
}
// ---------------------------------------------------------------------------
// Transaction details
// ---------------------------------------------------------------------------

class TransactionDetailsSheet extends StatelessWidget {
  final IconData? categoryIcon;
  final Color? categoryTint;
  final String? categoryArtwork;
  final int? categorySymbol;
  final Map<String, dynamic> row;
  final String amount;
  final List<Map<String, dynamic>> labels;
  final String Function(String) category;
  final String Function(String) eventType;
  const TransactionDetailsSheet({
    super.key,
    this.categoryIcon,
    this.categoryTint,
    this.categoryArtwork,
    this.categorySymbol,
    required this.row,
    required this.amount,
    required this.labels,
    required this.category,
    required this.eventType,
  });

  @override
  Widget build(BuildContext context) => _glassBuild(context);

  Widget _glassBuild(BuildContext context) {
    final s = AppLocalizations.of(context);
    final kind = row['kind'] as String;
    final linked = row['linked_interest'] == 1;
    final editable =
        !linked && const ['income', 'expense', 'transfer'].contains(kind);
    final stamp = DateTime.fromMillisecondsSinceEpoch(row['stamp'] as int);
    final material = MaterialLocalizations.of(context);
    final heading = category(row['title'] as String? ?? eventType(kind));
    final tint = Brand.typeColor(context, kind);
    final muted = Brand.colors(context).muted;
    final note = (row['note'] as String? ?? '').trim();
    final masked = amount == '••••';
    final signed = masked
        ? '••••'
        : '${kind == 'expense' || kind == 'adjustment_down'
              ? '−'
              : kind == 'income' || kind == 'adjustment_up'
              ? '+'
              : ''}${amount.replaceAll('₹', '')}';
    final text = amount.replaceAll('₹', '');
    final dot = text.lastIndexOf('.');
    final whole = masked ? '••••' : (dot < 0 ? text : text.substring(0, dot));
    final fraction = masked ? '' : (dot < 0 ? '.00' : text.substring(dot));
    final symbol = masked || !amount.contains('₹') ? '' : '₹';

    return GlassCanvas(
      composer: true,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Row(
                  children: [
                    GlassTap(
                      label: s.close,
                      onTap: () => Navigator.pop(context),
                      child: GlassPanel(
                        radius: 22,
                        light: true,
                        padding: const EdgeInsets.all(9),
                        child: const Icon(Icons.arrow_back_rounded, size: 22),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        s.transactionDetails,
                        textAlign: TextAlign.center,
                        style: glassText(
                          19,
                          weight: FontWeight.w600,
                          spacing: -.45,
                        ),
                      ),
                    ),
                    if (editable)
                      GlassTap(
                        label: s.transactionActions,
                        onTap: () async {
                          final action = await _showActions(
                            context,
                            heading,
                            signed,
                          );
                          if (action != null && context.mounted) {
                            Navigator.pop(context, action);
                          }
                        },
                        child: GlassPanel(
                          radius: 22,
                          light: true,
                          padding: const EdgeInsets.all(9),
                          child: const Icon(Icons.more_horiz, size: 22),
                        ),
                      )
                    else
                      const SizedBox(width: 42),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 184,
                      height: 184,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white12),
                      ),
                    ),
                    Container(
                      width: 144,
                      height: 144,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white12),
                      ),
                    ),
                    Container(
                      width: 104,
                      height: 104,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            tint.withValues(alpha: .95),
                            tint.withValues(alpha: .28),
                          ],
                        ),
                        border: Border.all(color: Colors.white24),
                        boxShadow: [
                          BoxShadow(
                            color: tint.withValues(alpha: .30),
                            blurRadius: 32,
                          ),
                        ],
                      ),
                      child: Center(
                        child: CategoryGlyph(
                          row['title'] as String? ?? eventType(kind),
                          size: 52,
                          iconOverride: categoryIcon,
                          tintOverride: Colors.white,
                          artwork: categoryArtwork,
                          symbol: categorySymbol,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '$heading · ${eventType(kind)}',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: glassText(14, family: 'Inter', color: muted),
              ),
              const SizedBox(height: 8),
              GlassAmount(
                whole: whole,
                fraction: fraction,
                symbol: symbol,
                spoken: amount,
              ),
              const SizedBox(height: 20),
              GlassGroup(
                composer: true,
                children: [
                  GlassCell(
                    title: s.fromAccount,
                    icon: 'g9ae5c2526',
                    value: row['account'] as String,
                  ),
                  if (row['target'] != null)
                    GlassCell(
                      title: s.destination,
                      icon: 'g9ae5c2526',
                      value: row['target'] as String,
                    ),
                  if (row['title'] != null)
                    GlassCell(
                      title: s.category,
                      icon: 'g56633631b',
                      value: category(row['title'] as String),
                    ),
                  GlassCell(
                    title: s.date,
                    icon: 'g6268583ae',
                    value: material.formatMediumDate(stamp),
                  ),
                  GlassCell(
                    title: s.time,
                    icon: 'gb8c6c2899',
                    value: material.formatTimeOfDay(
                      TimeOfDay.fromDateTime(stamp),
                    ),
                  ),
                  if (note.isNotEmpty)
                    GlassCell(title: s.note, icon: 'g85f05d1a0', value: note),
                ],
              ),
              if (labels.isNotEmpty) ...[
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.labels,
                        style: glassText(16, weight: FontWeight.w600),
                      ),
                    ),
                    if (editable)
                      Flexible(
                        child: GlassTap(
                          onTap: () => Navigator.pop(context, 'edit'),
                          child: Text(
                            s.edit,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: glassText(
                              13,
                              color: GlassScope.of(context).link,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final label in labels)
                      GlassPanel(
                        light: true,
                        radius: 22,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 8,
                        ),
                        child: Text(
                          label['name'] as String,
                          style: glassText(12.5),
                        ),
                      ),
                  ],
                ),
              ],
              if (linked) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.link_rounded, size: 16, color: muted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${s.emi} · ${s.interest}',
                        style: glassText(12, color: muted),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 26),
              if (editable)
                GlassAction(
                  text: s.editTransaction,
                  leading: const GlassGlyph('g34fcf2b4f', size: 20),
                  onPressed: () => Navigator.pop(context, 'edit'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<String?> _showActions(
    BuildContext context,
    String heading,
    String signed,
  ) {
    final s = AppLocalizations.of(context);
    return showPaisaroSheet<String>(
      context: context,
      dragHandle: false,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(),
      builder: (ctx) => GlassCanvas(
        composer: true,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const SizedBox(width: 40),
                    Expanded(
                      child: Text(
                        s.transactionActions,
                        textAlign: TextAlign.center,
                        style: glassText(
                          19,
                          weight: FontWeight.w600,
                          spacing: -.45,
                        ),
                      ),
                    ),
                    GlassTap(
                      label: s.close,
                      onTap: () => Navigator.pop(ctx),
                      child: GlassPanel(
                        radius: 22,
                        light: true,
                        padding: const EdgeInsets.all(9),
                        child: const Icon(Icons.close_rounded, size: 20),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                GlassPanel(
                  light: true,
                  radius: 23,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          heading,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: glassText(15, weight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            signed,
                            style: glassText(15, weight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                GlassGroup(
                  composer: true,
                  children: [
                    GlassCell(
                      title: s.edit,
                      icon: 'g85f05d1a0',
                      onTap: () => Navigator.pop(ctx, 'edit'),
                    ),
                    GlassCell(
                      title: s.duplicate,
                      icon: 'gf80df6988',
                      onTap: () => Navigator.pop(ctx, 'copy'),
                    ),
                    GlassCell(
                      title: s.deleteTransaction,
                      icon: 'g2a3414b20',
                      color: Brand.expenseOf(ctx),
                      onTap: () => Navigator.pop(ctx, 'delete'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                GlassAction(text: s.close, onPressed: () => Navigator.pop(ctx)),
              ],
            ),
          ),
        ),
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
  bool submitted = false;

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
    account = widget.accounts.any((a) => a['id'] == widget.account)
        ? widget.account
        : null;
    category = widget.categories.any((x) => x['id'] == widget.category)
        ? widget.category
        : null;
    label = widget.labels.any((x) => x['id'] == widget.label)
        ? widget.label
        : null;
    range = widget.range;
  }

  @override
  void dispose() {
    text.dispose();
    minimum.dispose();
    maximum.dispose();
    super.dispose();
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

  Future<int?> _pickRow(
    String title,
    List<Map<String, dynamic>> rows,
    int? selected,
    String Function(Map<String, dynamic>) name,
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
                AccountCell(
                  title: title,
                  trailing: selected == null
                      ? GlassGlyph(
                          'g832266c79',
                          size: 16,
                          color: accountLink(context),
                        )
                      : null,
                  onTap: () => Navigator.pop(ctx, 0),
                ),
                for (final row in rows)
                  AccountCell(
                    title: name(row),
                    trailing: row['id'] == selected
                        ? GlassGlyph(
                            'g832266c79',
                            size: 16,
                            color: accountLink(context),
                          )
                        : null,
                    onTap: () => Navigator.pop(ctx, row['id'] as int),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> _pickDate(bool from) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: from
          ? range?.start ?? DateTime.now()
          : range?.end ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (picked == null || !mounted) return;
    setState(() {
      final start = from ? picked : range?.start ?? picked;
      final end = from ? range?.end ?? picked : picked;
      range = DateTimeRange(
        start: start.isAfter(end) ? picked : start,
        end: start.isAfter(end) ? start : end,
      );
    });
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 0, 2, 8),
    child: Text(
      title,
      style: accountText(16, weight: FontWeight.w600, spacing: -.45),
    ),
  );

  Widget _chip(String label, bool selected, VoidCallback onTap) =>
      SearchFilterChip(label: label, selected: selected, onTap: onTap);

  Widget _fieldPair(Widget first, Widget second) => LayoutBuilder(
    builder: (context, box) {
      // Preserve room for the date, calendar tile and chevron at large scales.
      if (box.maxWidth <
          340 * MediaQuery.textScalerOf(context).scale(12) / 12) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [first, const SizedBox(height: 12), second],
        );
      }
      return Row(
        children: [
          Expanded(child: first),
          const SizedBox(width: 12),
          Expanded(child: second),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final now = DateUtils.dateOnly(DateTime.now());
    final shortcuts = <String, DateTimeRange>{
      s.today: DateTimeRange(start: now, end: now),
      s.thisWeek: DateTimeRange(
        start: now.subtract(Duration(days: now.weekday - 1)),
        end: now.add(Duration(days: 7 - now.weekday)),
      ),
      s.thisMonth: DateTimeRange(
        start: DateTime(now.year, now.month),
        end: DateTime(now.year, now.month + 1, 0),
      ),
    };
    final accountName =
        widget.accounts.where((a) => a['id'] == account).firstOrNull?['name']
            as String?;
    final categoryLabel =
        widget.categories.where((c) => c['id'] == category).firstOrNull?['name']
            as String?;
    final labelName =
        widget.labels.where((l) => l['id'] == label).firstOrNull?['name']
            as String?;
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: SizedBox(
              height: 55,
              child: Row(
                children: [
                  AccountTopBar.circle(
                    glyph: 'g7bd42deba',
                    label: MaterialLocalizations.of(context).backButtonTooltip,
                    onTap: () => Navigator.maybePop(context),
                  ),
                  Expanded(
                    child: Text(
                      s.filters,
                      textAlign: TextAlign.center,
                      style: accountText(
                        18,
                        weight: FontWeight.w600,
                        spacing: -.55,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: MediaQuery.textScalerOf(context)
                        .scale(40)
                        .clamp(48.0, 84.0),
                    child: TextButton(
                      onPressed: () =>
                          Navigator.pop(context, _draft(cleared: true)),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                      ),
                      child: Text(
                        'Reset',
                        style: accountText(12.5, color: accountLink(context)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 8, 21, 24),
              children: [
                _section('Transaction type'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _chip(
                      s.all,
                      kind == null,
                      () => setState(() => kind = null),
                    ),
                    _chip(
                      s.income,
                      kind == 'income',
                      () => setState(() => kind = 'income'),
                    ),
                    _chip(
                      s.expense,
                      kind == 'expense',
                      () => setState(() => kind = 'expense'),
                    ),
                    _chip(
                      s.transfer,
                      kind == 'transfer',
                      () => setState(() => kind = 'transfer'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _section('Date range'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final entry in shortcuts.entries)
                      _chip(entry.key, range == entry.value, () {
                        setState(() => range = entry.value);
                      }),
                  ],
                ),
                const SizedBox(height: 10),
                _fieldPair(
                  _fieldCell(
                    'From',
                    range == null
                        ? 'Any date'
                        : MaterialLocalizations.of(context)
                              .formatMediumDate(range!.start),
                    () => _pickDate(true),
                    glyph: 'g6268583ae',
                  ),
                  _fieldCell(
                    'To',
                    range == null
                        ? 'Any date'
                        : MaterialLocalizations.of(context)
                              .formatMediumDate(range!.end),
                    () => _pickDate(false),
                    glyph: 'g6268583ae',
                  ),
                ),
                const SizedBox(height: 20),
                _section('Amount range'),
                _fieldPair(
                  GlassPanel(
                    light: true,
                    radius: 18,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: TextField(
                      controller: minimum,
                      key: const ValueKey('filter-minimum'),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: accountText(15),
                      decoration: GlassInputDecoration(
                        labelText: 'Minimum',
                        prefixText: '₹ ',
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                        labelStyle: accountMuted(context, 12),
                        prefixStyle: accountMuted(context, 14),
                      ),
                    ),
                  ),
                  GlassPanel(
                    light: true,
                    radius: 18,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: TextField(
                      controller: maximum,
                      key: const ValueKey('filter-maximum'),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: accountText(15),
                      decoration: GlassInputDecoration(
                        labelText: 'Maximum',
                        prefixText: '₹ ',
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                        labelStyle: accountMuted(context, 12),
                        prefixStyle: accountMuted(context, 14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _section('Narrow results'),
                AccountGroup(
                  children: [
                    AccountCell(
                      title: s.account,
                      glyph: 'g9ae5c2526',
                      tint: const Color(0xFF8DBEFF),
                      value: accountName ?? s.allAccounts,
                      onTap: () async {
                        final picked = await _pickRow(
                          s.allAccounts,
                          widget.accounts,
                          account,
                          (r) => r['name'] as String,
                        );
                        if (picked == null) return;
                        setState(() => account = picked == 0 ? null : picked);
                      },
                    ),
                    AccountCell(
                      title: s.category,
                      glyph: 'gba6195aaa',
                      tint: const Color(0xFFF7C47C),
                      value: categoryLabel == null
                          ? s.all
                          : widget.categoryName(categoryLabel),
                      onTap: () async {
                        final picked = await _pickRow(
                          s.all,
                          widget.categories,
                          category,
                          (r) => widget.categoryName(r['name'] as String),
                        );
                        if (picked == null) return;
                        setState(() => category = picked == 0 ? null : picked);
                      },
                    ),
                    AccountCell(
                      title: s.labels,
                      glyph: 'g56633631b',
                      tint: const Color(0xFFBCA0FF),
                      value: labelName ?? s.all,
                      onTap: widget.labels.isEmpty
                          ? null
                          : () async {
                              final picked = await _pickRow(
                                s.all,
                                widget.labels,
                                label,
                                (r) => r['name'] as String,
                              );
                              if (picked == null) return;
                              setState(
                                () => label = picked == 0 ? null : picked,
                              );
                            },
                    ),
                  ],
                ),
                if (amountError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    amountError!,
                    style: accountText(
                      12.5,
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
              text: s.applyFilters,
              leading: const GlassGlyph('g34fcf2b4f', size: 20),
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
                  if (submitted) return;
                  submitted = true;
                  Navigator.pop(context, draft);
                } on FormatException {
                  setState(() => amountError = s.invalidAmount);
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _fieldCell(
    String label,
    String value,
    VoidCallback onTap, {
    required String glyph,
  }) => GlassPanel(
    light: true,
    radius: 18,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    child: AccountCell(
      title: label,
      subtitle: value,
      glyph: glyph,
      tint: const Color(0xFF8DBEFF),
      onTap: onTap,
    ),
  );
}

/// The filter sheet and the search summary share the same tap target and ink.
class SearchFilterChip extends StatelessWidget {
  const SearchFilterChip({
    super.key,
    required this.label,
    this.selected,
    this.onTap,
  });

  final String label;
  final bool? selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scope = GlassScope.of(context);
    final active = selected == true;
    final face = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: accountText(
            12.5,
            weight: FontWeight.w500,
            color: active ? Colors.white : scope.ink,
          ),
        ),
      ),
    );
    final surface = active
        ? Material(
            color: scope.light
                ? Theme.of(context).colorScheme.primary
                : scope.skin.accent,
            borderRadius: BorderRadius.circular(24),
            child: face,
          )
        : GlassPanel(
            light: true,
            radius: 24,
            padding: EdgeInsets.zero,
            child: face,
          );
    // The period menu owns its gesture and semantics.
    return onTap == null
        ? ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: surface,
          )
        : GlassTap(
            onTap: onTap,
            selected: selected,
            label: label,
            child: surface,
          );
  }
}
