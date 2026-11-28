import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'app/design.dart';
import 'app/app_version.dart';
import 'app/flows.dart';
import 'app/navigation.dart';
import 'app/glass_icon.dart';
import 'app/search_discovery.dart';
import 'app/transaction_row.dart';
import 'app/daily_feed.dart';
import 'app/overview.dart';
import 'app/groups.dart';
import 'app/budgets.dart';
import 'app/lending.dart';
import 'app/loans.dart';
import 'app/reports.dart';
import 'app/alerts.dart';
import 'app/data_tools.dart';
import 'app/lock.dart';
import 'app/prefs.dart';
import 'app/settings.dart';
import 'l10n/app_localizations.dart';
import 'l10n/home_greeting.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/database.dart';
import 'core/money.dart';
import 'core/finance_insights.dart';
import 'app/profile.dart';
import 'app/balance_chart.dart';
import 'app/accounts_carousel.dart';
import 'app/selection_fade.dart';

final ledger = Provider((ref) => Ledger());
final router = GoRouter(
  routes: [GoRoute(path: '/', builder: (_, _) => const Book())],
);

void main() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Inter',
    ], await rootBundle.loadString('assets/fonts/Inter-OFL.txt'));
  });
  runApp(const ProviderScope(child: Paisaro()));
}

class Paisaro extends ConsumerWidget {
  const Paisaro({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (ctx) => AppLocalizations.of(ctx).brand,
      routerConfig: router,
      theme: Brand.theme(Brightness.light),
      darkTheme: Brand.theme(Brightness.dark),
      themeMode: ref.watch(appearance),
      locale: Locale(ref.watch(language)),
      supportedLocales: const [Locale('en'), Locale('hi')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: Brand.systemBars(Theme.of(context).brightness),
        child: LockGate(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}

typedef RowData = Map<String, dynamic>;

class Book extends ConsumerStatefulWidget {
  const Book({super.key});
  @override
  ConsumerState<Book> createState() => _BookState();
}

class _BookState extends ConsumerState<Book>
    with SingleTickerProviderStateMixin {
  late final AnimationController historyFade;
  Ledger get db => ref.read(ledger);
  AppLocalizations get s => AppLocalizations.of(context);

  List<RowData> accounts = [];
  List<RowData> events = [];
  List<RowData> categories = [];
  List<RowData> labels = [];
  List<RowData> recent = [];
  List<RowData> accountEvents = [];
  List<RowData> alerts = [];

  String query = '';
  String profileName = '';
  String? filterKind;
  int? filterAccount, filterCategory, filterLabel;
  int? filterMinimum, filterMaximum;
  HistoryOrder historyOrder = HistoryOrder.newest;
  DateTimeRange? range;

  int tab = 0, total = 0, spent = 0, earned = 0, limit = 30, unread = 0;
  int accountPage = 0, accountLimit = 12;
  int? selectedAccountId;
  bool showArchived = false;
  int accIn = 0, accOut = 0;

  final PageController pages = PageController(viewportFraction: 0.9);
  final TextEditingController search = TextEditingController();
  Timer? searchDebounce;
  Timer? greetingTimer;

  bool ready = false,
      hidden = false,
      loadFailed = false,
      opaqueNavigation = false;
  int loadVersion = 0;
  int dataRevision = 0, transactionVersion = 0;
  bool transactionsLoading = false, transactionsFailed = false;
  bool welcomeNeeded = false;
  int selectedVersion = 0;
  bool accountLoading = false, accountFailed = false;
  List<BalancePoint> balancePoints = [];
  bool lowMemoryDevice = false;
  final Set<int> visitedTabs = {0};

  @override
  void initState() {
    super.initState();
    historyFade = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      value: 1,
    );
    refresh();
    _deviceCapabilities();
    _scheduleGreetingRefresh();
  }

  void _scheduleGreetingRefresh() {
    greetingTimer?.cancel();
    final now = DateTime.now();
    greetingTimer = Timer(nextGreetingChange(now).difference(now), () {
      if (!mounted) return;
      setState(() {});
      _scheduleGreetingRefresh();
    });
  }

  Future<void> _deviceCapabilities() async {
    try {
      final low = await const MethodChannel('app.paisaro/device')
          .invokeMethod<bool>('isLowRamDevice');
      if (mounted && low == true) setState(() => lowMemoryDevice = true);
    } on PlatformException {
      /* Conservative, high-opacity glass remains. */
    } on MissingPluginException {
      /* Non-Android test/desktop host. */
    }
  }

  @override
  void dispose() {
    historyFade.dispose();
    searchDebounce?.cancel();
    greetingTimer?.cancel();
    search.dispose();
    pages.dispose();
    super.dispose();
  }

  // --------------------------------------------------------------- helpers
  String categoryName(String name) => switch (name) {
    'Food & Dining' => s.category0,
    'Transport' => s.category1,
    'Shopping' => s.category2,
    'Groceries' => s.category3,
    'Rent' => s.category4,
    'Bills & Utilities' => s.category5,
    'Education' => s.category6,
    'Health' => s.category7,
    'Entertainment' => s.category8,
    'Travel' => s.category9,
    'Subscriptions' => s.category10,
    'Loan Interest' => s.category11,
    'Other Expenses' => s.category12,
    'Salary' => s.category13,
    'Freelancing' => s.category14,
    'Business' => s.category15,
    'Allowance' => s.category16,
    'Gifts' => s.category17,
    'Interest' => s.category18,
    'Other Income' => s.category19,
    _ => name,
  };

  String accountType(String kind) => switch (kind) {
    'Bank' => s.bank,
    'Cash' => s.cash,
    'Wallet' => s.wallet,
    'UPI' => s.upi,
    'Debit' => s.debitCard,
    'Credit' => s.creditCard,
    'Savings' => s.savingsAccount,
    _ => kind,
  };

  String eventType(String kind) => switch (kind) {
    'income' => s.income,
    'expense' => s.expense,
    'adjustment_up' || 'adjustment_down' => s.balanceAdjustment,
    'loan' => s.loanProceeds,
    'emi' => s.emi,
    'lend' => s.lent,
    'borrow' => s.borrowed,
    'received' || 'repaid' => s.repayment,
    _ => s.transfer,
  };

  String amount(int n) => hidden ? '••••' : rupees(n);

  List<RowData> get visibleAccounts =>
      accounts.where((a) => (showArchived || a['archived'] == 0)).toList();

  List<RowData> get bankAccounts => visibleAccounts;

  RowData? get selectedAccount {
    return visibleAccounts
        .where((row) => row['id'] == selectedAccountId)
        .firstOrNull;
  }

  Future<void> refresh() async {
    try {
      await load();
    } catch (_) {
      if (mounted) setState(() => loadFailed = true);
    }
  }

  Future<void> load() async {
    final version = ++loadVersion;
    final historyLoad = _loadTransactions();
    final allLabels = await db.rows('SELECT * FROM labels ORDER BY name');
    final a = await db.rows(
      'SELECT a.*,COALESCE(b.balance,0) balance FROM accounts a LEFT JOIN (SELECT account,SUM(delta) balance FROM entries GROUP BY account) b ON b.account=COALESCE(a.bank_id,a.id) ORDER BY a.archived,a.preferred DESC,a.id',
    );
    final latest = await db.history(limit: 31);
    final c = await db.rows('SELECT * FROM categories ORDER BY id');
    final prefs = {
      for (final r in await db.rows('SELECT * FROM settings'))
        r['key']: r['value'],
    };
    final firstLaunch = a.isEmpty && prefs.isEmpty;
    if (prefs['welcome_completed'] != 'true' && !firstLaunch) {
      await db.setting('welcome_completed', 'true');
    }
    final now = DateTime.now();
    final summary = await db.rows(
      'SELECT kind,SUM(amount) n FROM events WHERE stamp>=${DateTime(now.year, now.month).millisecondsSinceEpoch} AND stamp<${DateTime(now.year, now.month + 1).millisecondsSinceEpoch} GROUP BY kind',
    );
    final alertRows = await db.rows(
      'SELECT COUNT(*) n FROM alerts WHERE active=1 AND seen=0',
    );
    final cards = await db.rows('SELECT account,credit_limit FROM cards');
    _creditLimits
      ..clear()
      ..addEntries(
        cards.map(
          (r) => MapEntry(r['account'] as int, r['credit_limit'] as int),
        ),
      );

    // Selected account history, only after the account list is known.
    if (!mounted || version != loadVersion) return;
    final selectedId = selectedAccountId;
    accounts = a;
    final nextPage = visibleAccounts.indexWhere(
      (row) => row['id'] == selectedId,
    );
    accountPage = nextPage < 0 ? 0 : nextPage;
    if (nextPage < 0) {
      selectedAccountId = visibleAccounts.firstOrNull?['id'] as int?;
    }
    ref.read(language.notifier).change(prefs['language'] ?? 'en');
    ref
        .read(appearance.notifier)
        .change(
          ThemeMode.values.firstWhere(
            (mode) => mode.name == prefs['theme'],
            orElse: () => ThemeMode.system,
          ),
        );
    setState(() {
      recent = latest;
      categories = c;
      labels = allLabels;
      ready = true;
      welcomeNeeded = firstLaunch;
      dataRevision++;
      loadFailed = false;
      hidden = prefs['hidden'] == 'true';
      profileName = (prefs['profile_name'] as String? ?? '').trim();
      opaqueNavigation = prefs['opaque_navigation'] == 'true';
      unread = alertRows.first['n'] as int;
      total = a
          .where(
            (r) =>
                r['included'] == 1 &&
                r['archived'] == 0 &&
                r['bank_id'] == null &&
                r['kind'] != 'Credit',
          )
          .fold(0, (n, r) => n + (r['balance'] as int));
      final sums = {for (final r in summary) r['kind']: r['n']};
      spent = sums['expense'] ?? 0;
      earned = sums['income'] ?? 0;
    });
    // Home is ready from the data above; account history and the full
    // transaction list have their own loading states and need not hold it up.
    await Future.wait([historyLoad, _loadSelected()]);
    if (!mounted || version != loadVersion) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && pages.hasClients && pages.page?.round() != accountPage) {
        pages.jumpToPage(accountPage);
      }
    });
    if (prefs.keys.any((key) => key.toString().startsWith('notify_'))) {
      try {
        await syncAlerts(db, s);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(s.failed)));
        }
      }
    }
  }

  /// Current-month in/out for one account. Bank accounts use ledger entries so
  /// linked UPI/debit instruments are included without double counting; an
  /// instrument uses its own events because the ledger entry belongs to its
  /// parent bank.
  Future<(int, int)> _accountSums(RowData account, DateTime now) async {
    final start = DateTime(now.year, now.month).millisecondsSinceEpoch;
    final end = DateTime(now.year, now.month + 1).millisecondsSinceEpoch;
    if (account['bank_id'] == null) {
      final rows = await db.query(
        "SELECT COALESCE(SUM(CASE WHEN v.kind='income' AND e.delta>0 THEN e.delta ELSE 0 END),0) inflow,COALESCE(SUM(CASE WHEN v.kind='expense' AND e.delta<0 THEN -e.delta ELSE 0 END),0) outflow FROM entries e JOIN events v ON v.id=e.event WHERE e.account=? AND v.kind IN ('income','expense') AND v.stamp>=? AND v.stamp<?",
        [account['id'], start, end],
      );
      return (rows.first['inflow'] as int, rows.first['outflow'] as int);
    }
    final rows = await db.query(
      "SELECT COALESCE(SUM(CASE WHEN v.kind='income' AND l.delta>0 THEN l.delta ELSE 0 END),0) inflow,COALESCE(SUM(CASE WHEN v.kind='expense' AND l.delta<0 THEN -l.delta ELSE 0 END),0) outflow FROM entries l JOIN events v ON v.id=l.event WHERE l.account=? AND (v.source=? OR v.destination=?) AND v.kind IN ('income','expense') AND v.stamp>=? AND v.stamp<?",
      [account['bank_id'], account['id'], account['id'], start, end],
    );
    return (rows.first['inflow'] as int, rows.first['outflow'] as int);
  }

  Future<void> _loadSelected() async {
    if (!mounted) return;
    final selected = selectedAccount;
    final selectedId = selected?['id'];
    final version = ++selectedVersion;
    setState(() {
      accountLoading = true;
      accountFailed = false;
    });
    try {
      final now = DateTime.now();
      final sums = selected != null
          ? await _accountSums(selected, now)
          : await _allAccountSums(now);
      final points = selected == null
          ? await db.allAccountsBalanceHistory(now)
          : await db.accountBalanceHistory(selected, now);
      final rows = await db.history(
        account: selectedId as int?,
        limit: accountLimit,
      );
      if (!mounted ||
          version != selectedVersion ||
          selectedAccount?['id'] != selectedId) {
        return;
      }
      setState(() {
        accountEvents = rows;
        accIn = sums.$1;
        accOut = sums.$2;
        balancePoints = points;
        accountLoading = false;
      });
      historyFade.forward(
        from: tab == 2 && !MediaQuery.disableAnimationsOf(context) ? .65 : 1,
      );
    } catch (_) {
      if (mounted && version == selectedVersion) {
        setState(() {
          accountLoading = false;
          accountFailed = true;
        });
      }
    }
  }

  Future<(int, int)> _allAccountSums(DateTime now) async {
    final rows = await db.query(
      "SELECT COALESCE(SUM(CASE WHEN kind='income' THEN amount ELSE 0 END),0) income,COALESCE(SUM(CASE WHEN kind='expense' THEN amount ELSE 0 END),0) expense FROM events WHERE stamp>=? AND stamp<?",
      [
        DateTime(now.year, now.month).millisecondsSinceEpoch,
        DateTime(now.year, now.month + 1).millisecondsSinceEpoch,
      ],
    );
    return (rows.single['income'] as int, rows.single['expense'] as int);
  }

  void selectAccount(int index) {
    if (index < 0 || index >= visibleAccounts.length) return;
    if (index == accountPage) return;
    HapticFeedback.selectionClick();
    setState(() {
      accountPage = index;
      selectedAccountId = visibleAccounts[index]['id'] as int;
      accountLimit = 12;
    });
    if (pages.hasClients && pages.page?.round() != index) {
      if (MediaQuery.disableAnimationsOf(context)) {
        pages.jumpToPage(index);
      } else {
        pages.animateToPage(
          index,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
      }
    }
    _loadSelected();
  }

  // ------------------------------------------------------------- actions
  Future<void> form({
    int? payCard,
    bool account = false,
    RowData? event,
    bool duplicate = false,
  }) async {
    FocusScope.of(context).unfocus();
    if (account) {
      final saved = await showPaisaroSheet<bool>(
        context: context,
        builder: (_) => AccountComposer(db: db, accounts: accounts),
      );
      if (saved == true) await refresh();
      return;
    }
    if (!accounts.any((row) => row['archived'] == 0)) {
      final add = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(s.addAccount),
          content: Text(s.accountRequiredHelp),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.addAccount),
            ),
          ],
        ),
      );
      if (add == true && mounted) await form(account: true);
      return;
    }
    final saved = await showPaisaroSheet<bool>(
      context: context,
      builder: (_) => TransactionComposer(
        db: db,
        accounts: accounts,
        categories: categories,
        labels: labels,
        onLabelsChanged: (rows) {
          if (mounted) setState(() => labels = rows);
        },
        event: event,
        duplicate: duplicate,
        payCard: payCard,
        category: categoryName,
      ),
    );
    if (saved == true) {
      await refresh();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.saved)));
      }
    }
  }

  Future<void> pref(String key, String value) async {
    await db.setting(key, value);
    if (key == 'hidden' && mounted) {
      setState(() => hidden = value == 'true');
    } else {
      await refresh();
    }
  }

  Future<void> _loadTransactions() async {
    if (!mounted) return;
    searchDebounce?.cancel();
    final version = ++transactionVersion;
    setState(() {
      transactionsLoading = true;
      transactionsFailed = false;
    });
    try {
      final rows =
          filterMinimum != null ||
              filterMaximum != null ||
              historyOrder != HistoryOrder.newest
          ? (await db.searchHistory(
              HistoryScope(
                query: query,
                kind: filterKind,
                account: filterAccount,
                category: filterCategory,
                label: filterLabel,
                start: range?.start,
                end: range == null
                    ? null
                    : DateTime(
                        range!.end.year,
                        range!.end.month,
                        range!.end.day + 1,
                      ),
                minimum: filterMinimum,
                maximum: filterMaximum,
              ),
              limit: limit,
              order: historyOrder,
            )).rows
          : await db.history(
              query: query,
              kind: filterKind,
              account: filterAccount,
              category: filterCategory,
              label: filterLabel,
              start: range?.start,
              end: range == null
                  ? null
                  : DateTime(
                      range!.end.year,
                      range!.end.month,
                      range!.end.day + 1,
                    ),
              limit: limit,
            );
      if (mounted && version == transactionVersion) {
        setState(() {
          events = rows;
          transactionsLoading = false;
        });
      }
    } catch (_) {
      if (mounted && version == transactionVersion) {
        setState(() {
          transactionsLoading = false;
          transactionsFailed = true;
        });
      }
    }
  }

  Future<bool> confirm() async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(s.deletePrompt),
          content: Text(
            s.deleteRecordHelp,
            style: const TextStyle(fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(s.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(ctx).colorScheme.error,
                foregroundColor: Theme.of(ctx).colorScheme.onError,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.delete),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> details(RowData row) async {
    FocusScope.of(context).unfocus();
    final meta = categories
        .where((c) => c['id'] == row['category'])
        .firstOrNull;
    final ids = await db.eventLabels(row['id']);
    final tags = labels.where((l) => ids.contains(l['id'])).toList();
    if (!mounted) return;
    final action = await showPaisaroSheet<String>(
      context: context,
      builder: (_) => TransactionDetailsSheet(
        categoryIcon: meta == null
            ? null
            : categoryIconFor(
                meta['name'],
                meta['icon'],
                Theme.of(context).colorScheme,
              ),
        categoryTint: meta == null
            ? null
            : palette[(meta['color'] as int).clamp(0, 4)],
        row: row,
        amount: amount(row['amount']),
        labels: tags,
        category: categoryName,
        eventType: eventType,
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'delete') {
      if (await confirm()) {
        await db.remove(row['id']);
        await refresh();
      }
    } else if (action == 'edit' || action == 'copy') {
      await form(event: row, duplicate: action == 'copy');
    }
  }

  Future<void> manage(RowData row) async {
    _lastAccountSave = null;
    final card = (await db.rows(
      'SELECT * FROM cards WHERE account=${row['id'] as int}',
    )).firstOrNull;
    final hasEntries = (await db.rows(
      'SELECT 1 FROM entries WHERE account=${row['id'] as int} UNION ALL SELECT 1 FROM events WHERE source=${row['id'] as int} OR destination=${row['id'] as int} UNION ALL SELECT 1 FROM accounts WHERE bank_id=${row['id'] as int} LIMIT 1',
    )).isNotEmpty;
    final linkedBank = row['bank_id'] == null
        ? null
        : accounts.where((a) => a['id'] == row['bank_id']).firstOrNull;
    final linkedCount = accounts.where((a) => a['bank_id'] == row['id']).length;
    if (!mounted) return;
    final action = await showPaisaroSheet<String>(
      context: context,
      builder: (_) => AccountManager(
        row: row,
        card: card,
        hasEntries: hasEntries,
        linkedBank: linkedBank,
        linkedCount: linkedCount,
        hidden: hidden,
        money: amount,
        accountType: accountType,
        onSave: (name, archived, included, preferred, icon, color) =>
            _lastAccountSave = (
              name,
              archived,
              included,
              preferred,
              icon,
              color,
            ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'editDetails') {
      final saved = await showPaisaroSheet<bool>(
        context: context,
        builder: (_) => AccountComposer(db: db, accounts: accounts, row: row),
      );
      if (saved == true) await refresh();
      return;
    }
    if (action == 'pay') {
      await form(payCard: row['id']);
      return;
    }
    if (action == 'history' || action == 'payments') {
      setState(() {
        clearFilters();
        filterAccount = row['id'];
        if (action == 'payments') filterKind = 'transfer';
        tab = 1;
      });
      await refresh();
      return;
    }
    if (action == 'delete') {
      if (!await confirm()) return;
      try {
        await db.deleteAccount(row['id']);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(s.failed)));
        }
        return;
      }
      await refresh();
      return;
    }
    if (action == 'save') {
      final payload = _lastAccountSave;
      if (payload == null) return;
      try {
        await db.updateAccount(
          row['id'],
          payload.$1,
          archived: payload.$2,
          included: payload.$3,
          preferred: payload.$4,
          icon: payload.$5,
          color: payload.$6,
        );
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(s.failed)));
        }
        return;
      }
      await refresh();
    }
  }

  // The manager returns its draft through this slot to keep the sheet stateless
  // from the caller's point of view.
  (String, bool, bool, bool, int, int)? _lastAccountSave;

  void clearFilters() {
    historyOrder = HistoryOrder.newest;
    filterMinimum = null;
    filterMaximum = null;
    searchDebounce?.cancel();
    filterAccount = null;
    filterCategory = null;
    filterLabel = null;
    filterKind = null;
    range = null;
    query = '';
    search.text = '';
    limit = 30;
    accountLimit = 12;
  }

  bool get filtersActive =>
      filterAccount != null ||
      filterCategory != null ||
      filterLabel != null ||
      filterKind != null ||
      range != null ||
      filterMinimum != null ||
      filterMaximum != null ||
      query.trim().isNotEmpty;

  Future<void> filters() async {
    final draft = await showPaisaroSheet<FilterDraft>(
      context: context,
      builder: (_) => FiltersSheet(
        query: query,
        kind: filterKind,
        account: filterAccount,
        category: filterCategory,
        label: filterLabel,
        range: range,
        minimum: filterMinimum,
        maximum: filterMaximum,
        accounts: accounts,
        categories: categories,
        labels: labels,
        categoryName: categoryName,
      ),
    );
    if (draft == null) return;
    clearFilters();
    if (!draft.cleared) {
      query = draft.query;
      search.text = draft.query;
      filterKind = draft.kind;
      filterAccount = draft.account;
      filterCategory = draft.category;
      filterLabel = draft.label;
      range = draft.range;
      filterMinimum = draft.minimum;
      filterMaximum = draft.maximum;
    }
    await _loadTransactions();
  }

  void onSearch(String value) {
    query = value;
    searchDebounce?.cancel();
    transactionVersion++;
    transactionsLoading = true;
    transactionsFailed = false;
    searchDebounce = Timer(const Duration(milliseconds: 280), () {
      limit = 30;
      _loadTransactions();
    });
    setState(() {});
  }

  Future<void> open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) await refresh();
  }

  // --------------------------------------------------------------- widgets
  Widget entry(RowData e, {int? perspective}) {
    final transfer = e['kind'] == 'transfer';
    var shown = amount(e['amount'] as int);
    final destinationOwner = accounts
        .where((a) => a['id'] == e['destination'])
        .firstOrNull;
    final incoming =
        transfer &&
        perspective != null &&
        (e['destination'] == perspective ||
            destinationOwner?['bank_id'] == perspective);
    if (transfer && perspective != null && shown != '••••') {
      shown = incoming ? '+$shown' : '−$shown';
    }
    return TransactionRow(
      row: e,
      hidden: hidden,
      categoryName: categoryName,
      eventType: eventType,
      amountOverride: transfer && perspective != null ? shown : null,
      onTap: () => details(e),
    );
  }

  Widget _homeHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Brand.screenX, 6, Brand.screenX, 8),
      child: Row(
        children: [
          const Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: PaisaroMark(size: 32, wordmark: true),
              ),
            ),
          ),
          IconButton(
            tooltip: s.more,
            onPressed: () => setState(() => tab = 3),
            icon: const GlassIcon(Icons.grid_view_outlined, size: 30),
          ),
          IconButton(
            tooltip: s.notifications,
            onPressed: () async {
              await open(
                AlertsPage(
                  db: db,
                  money: amount,
                  category: categoryName,
                  onChanged: refresh,
                ),
              );
            },
            icon: Badge.count(
              count: unread,
              isLabelVisible: unread > 0,
              child: const GlassIcon(
                Icons.notifications_none_rounded,
                size: 30,
              ),
            ),
          ),
          IconButton(
            tooltip: s.settings,
            onPressed: () => open(
              SettingsPage(
                db: db,
                accounts: accounts,
                hidden: hidden,
                money: amount,
                category: categoryName,
                onChanged: load,
              ),
            ),
            icon: const GlassIcon(Icons.settings_outlined, size: 30),
          ),
        ],
      ),
    );
  }

  Widget _balanceHero() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF151F78), Color(0xFF662AE5)],
        ),
        borderRadius: BorderRadius.circular(Brand.radiusXl),
      ),
      padding: const EdgeInsets.fromLTRB(20, 10, 12, 14),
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
                      s.totalBalance,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFFB9CDBF),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: s.toggleAmounts,
                onPressed: () => pref('hidden', (!hidden).toString()),
                icon: Icon(
                  hidden
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: Colors.white70,
                  size: 21,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          AnimatedSwitcher(
            duration: Brand.motion(context, const Duration(milliseconds: 300)),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.12),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: Align(
              key: ValueKey('balance-$hidden-$total'),
              alignment: Alignment.centerLeft,
              child: MoneyText(
                amount(total),
                style: Brand.balanceType.copyWith(color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${s.thisMonth} · ${MaterialLocalizations.of(context).formatMonthYear(DateTime.now())}',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: Colors.white70),
          ),
          const Divider(color: Colors.white24, height: 16),
          LayoutBuilder(
            builder: (context, box) {
              Widget metric(String label, int value) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: Colors.white70),
                  ),
                  const SizedBox(height: 6),
                  MoneyText(
                    amount(value),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              );
              final income = metric(s.income, earned);
              final expense = metric(s.expense, spent);
              double amountWidth(int value) {
                final painter = TextPainter(
                  text: TextSpan(
                    text: amount(value),
                    style: DefaultTextStyle.of(context).style
                        .copyWith(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  textDirection: Directionality.of(context),
                  textScaler: MediaQuery.textScalerOf(context),
                )..layout();
                final width = painter.width;
                painter.dispose();
                return width;
              }

              final available = (box.maxWidth - 16) / 2;
              return amountWidth(earned) > available ||
                      amountWidth(spent) > available ||
                      MediaQuery.textScalerOf(context).scale(14) > 21
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [income, const SizedBox(height: 16), expense],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: income),
                        const SizedBox(width: 16),
                        Expanded(child: expense),
                      ],
                    );
            },
          ),
        ],
      ),
    );
  }

  Widget _homeBody() {
    return DailyHomeFeed(
      db: db,
      revision: dataRevision,
      initial: recent,
      row: (row) => entry(row),
      onViewAll: () {
        setState(() {
          clearFilters();
          tab = 1;
        });
        _loadTransactions();
      },
      header: Column(
        children: [
          _homeHeader(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Brand.screenX),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: Brand.gap8),
                  child: Text(
                    homeGreeting(
                      Localizations.localeOf(context),
                      DateTime.now(),
                      profileName,
                    ),
                    key: const ValueKey('home-greeting'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Brand.colors(context).muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                _balanceHero(),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: QuickAction(
                        icon: Icons.savings_outlined,
                        label: s.budgets,
                        onTap: () => open(
                          Budgets(
                            db: db,
                            category: categoryName,
                            money: amount,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: QuickAction(
                        icon: Icons.handshake_outlined,
                        label: s.ious,
                        onTap: () => open(LendingPage(db: db, money: amount)),
                      ),
                    ),
                    Expanded(
                      child: QuickAction(
                        icon: Icons.calendar_month_outlined,
                        label: s.loans,
                        onTap: () => open(LoansPage(db: db, money: amount)),
                      ),
                    ),
                    Expanded(
                      child: QuickAction(
                        icon: Icons.label_outline_rounded,
                        label: s.labels,
                        onTap: () => open(
                          GroupsPage(
                            db: db,
                            labels: true,
                            hidden: hidden,
                            category: categoryName,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _transactionsBody() {
    final c = Brand.colors(context);
    final groupByDate =
        historyOrder == HistoryOrder.newest ||
        historyOrder == HistoryOrder.oldest;
    final groups = <DateTime, List<RowData>>{};
    for (final e in groupByDate ? events : <RowData>[]) {
      final d = DateTime.fromMillisecondsSinceEpoch(e['stamp'] as int);
      final key = DateTime(d.year, d.month, d.day);
      groups.putIfAbsent(key, () => []).add(e);
    }
    final today = DateUtils.dateOnly(DateTime.now());
    final children = <Widget>[if (!groupByDate) ...events.map((e) => entry(e))];
    for (final group in groups.entries) {
      final label = DateUtils.isSameDay(group.key, today)
          ? s.today
          : DateUtils.isSameDay(
              group.key,
              today.subtract(const Duration(days: 1)),
            )
          ? s.yesterday
          : MaterialLocalizations.of(context).formatMediumDate(group.key);
      children.add(
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 2),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: c.muted,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              Text(
                '${group.value.length}',
                style: TextStyle(fontSize: 12, color: c.muted),
              ),
            ],
          ),
        ),
      );
      children.addAll(
        group.value.map(
          (row) => TransactionRow(
            row: row,
            hidden: hidden,
            categoryName: categoryName,
            eventType: eventType,
            onTap: () => details(row),
          ),
        ),
      );
    }

    return ListView(
      key: const PageStorageKey('transactions'),
      padding: EdgeInsets.fromLTRB(0, 0, 0, Brand.bottomClearance(context)),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
          child: Row(
            children: [
              IconButton(
                tooltip: s.search,
                onPressed: () => setState(() => tab = 5),
                icon: const Icon(Icons.arrow_back),
              ),
              Expanded(
                child: Text(
                  s.transactions,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                tooltip: s.filters,
                onPressed: filters,
                icon: Badge(
                  isLabelVisible: filtersActive,
                  child: const GlassIcon(Icons.tune_rounded, size: 30),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
          child: TextField(
            controller: search,
            onChanged: onSearch,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: s.searchTransactions,
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: s.clear,
                      onPressed: () {
                        search.clear();
                        onSearch('');
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: SegmentedButton<String?>(
            segments: [
              ButtonSegment(value: null, label: Text(s.all)),
              ButtonSegment(value: 'income', label: Text(s.income)),
              ButtonSegment(value: 'expense', label: Text(s.expense)),
            ],
            selected: {
              ['income', 'expense'].contains(filterKind) ? filterKind : null,
            },
            showSelectedIcon: false,
            onSelectionChanged: (values) {
              setState(() {
                filterKind = values.single;
                limit = 30;
              });
              _loadTransactions();
            },
          ),
        ),
        if (filtersActive)
          Padding(
            padding: const EdgeInsets.fromLTRB(Brand.screenX, 10, 0, 2),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (filterKind != null)
                    _filterChip(eventType(filterKind!), () {
                      setState(() => filterKind = null);
                      _loadTransactions();
                    }),
                  if (filterAccount != null)
                    _filterChip(
                      (accounts
                                  .where((a) => a['id'] == filterAccount)
                                  .firstOrNull?['name'] ??
                              s.account)
                          as String,
                      () {
                        setState(() => filterAccount = null);
                        _loadTransactions();
                      },
                    ),
                  if (filterCategory != null)
                    _filterChip(
                      categoryName(
                        categories
                                    .where((x) => x['id'] == filterCategory)
                                    .firstOrNull?['name']
                                as String? ??
                            '',
                      ),
                      () {
                        setState(() => filterCategory = null);
                        _loadTransactions();
                      },
                    ),
                  if (filterLabel != null)
                    _filterChip(
                      (labels
                                  .where((l) => l['id'] == filterLabel)
                                  .firstOrNull?['name'] ??
                              s.labels)
                          as String,
                      () {
                        setState(() => filterLabel = null);
                        _loadTransactions();
                      },
                    ),
                  if (range != null)
                    _filterChip(
                      '${MaterialLocalizations.of(context).formatShortDate(range!.start)} – ${MaterialLocalizations.of(context).formatShortDate(range!.end)}',
                      () {
                        setState(() => range = null);
                        _loadTransactions();
                      },
                    ),
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: TextButton(
                      onPressed: () {
                        setState(clearFilters);
                        _loadTransactions();
                      },
                      child: Text(s.clear),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (transactionsLoading || transactionsFailed)
          AsyncContentPlaceholder(
            key: const ValueKey('transactions-pending'),
            failed: transactionsFailed,
            onRetry: _loadTransactions,
            child: events.isEmpty
                ? EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: filtersActive
                        ? s.noMatches
                        : s.noTransactionsYetTapToRecordYourFirstOne,
                    message: filtersActive ? s.noResults : null,
                    action: filtersActive
                        ? OutlinedButton(onPressed: () {}, child: Text(s.clear))
                        : null,
                  )
                : Column(
                    children: [
                      ...children.map(
                        (child) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: child,
                        ),
                      ),
                      if (events.length == limit)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Brand.screenX,
                          ),
                          child: OutlinedButton(
                            onPressed: () {},
                            child: Text(s.loadMore),
                          ),
                        ),
                    ],
                  ),
          )
        else if (events.isEmpty)
          EmptyState(
            icon: Icons.receipt_long_outlined,
            title: filtersActive
                ? s.noMatches
                : s.noTransactionsYetTapToRecordYourFirstOne,
            message: filtersActive ? s.noResults : null,
            action: filtersActive
                ? OutlinedButton(
                    onPressed: () {
                      setState(clearFilters);
                      _loadTransactions();
                    },
                    child: Text(s.clear),
                  )
                : null,
          )
        else ...[
          ...children.map(
            (child) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: child,
            ),
          ),
          if (events.length == limit)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Brand.screenX),
              child: OutlinedButton(
                onPressed: () {
                  limit += 30;
                  _loadTransactions();
                },
                child: Text(s.loadMore),
              ),
            ),
        ],
      ],
    );
  }

  Widget _filterChip(String label, VoidCallback onDeleted) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: InputChip(
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      onDeleted: onDeleted,
      deleteIconColor: Brand.colors(context).muted,
    ),
  );

  void _allDiscoveryTransactions(FilterDraft draft) {
    setState(() {
      query = draft.query;
      search.text = query;
      filterKind = draft.kind;
      filterAccount = draft.account;
      filterCategory = draft.category;
      filterLabel = draft.label;
      range = draft.range;
      filterMinimum = draft.minimum;
      filterMaximum = draft.maximum;
      historyOrder = draft.order;
      limit = 30;
      tab = 1;
    });
    _loadTransactions();
  }

  Widget _accountsBody() {
    final c = Brand.colors(context);
    final list = bankAccounts;
    final selected = selectedAccount;
    final selectedName = selected?['name'] as String? ?? s.allAccounts;

    return ListView(
      key: const PageStorageKey('accounts'),
      padding: EdgeInsets.fromLTRB(0, 0, 0, Brand.bottomClearance(context)),
      children: [
        ScreenHeader(
          title: s.accounts,
          actions: [
            if (MediaQuery.textScalerOf(context).scale(12) <= 15 &&
                MediaQuery.sizeOf(context).width >= 360)
              Tooltip(
                message: s.addAccount,
                child: TextButton.icon(
                  onPressed: () => form(account: true),
                  icon: const Icon(Icons.add, size: 20),
                  label: Text(
                    s.addAccount,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              )
            else
              IconButton(
                tooltip: s.addAccount,
                onPressed: () => form(account: true),
                icon: const Icon(Icons.add, size: 24),
              ),
            PopupMenuButton<bool>(
              tooltip: s.archived,
              initialValue: showArchived,
              onSelected: (value) {
                setState(() {
                  showArchived = value;
                  accountPage = 0;
                  final available = value
                      ? accounts
                      : accounts.where((a) => a['archived'] == 0).toList();
                  selectedAccountId = available.firstOrNull?['id'] as int?;
                });
                if (pages.hasClients) pages.jumpToPage(0);
                _loadSelected();
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: false, child: Text(s.activeAccounts)),
                PopupMenuItem(
                  value: true,
                  child: Text(s.includeArchivedAccounts),
                ),
              ],
            ),
          ],
        ),
        if (list.isNotEmpty)
          AccountsCarousel(
            controller: pages,
            accounts: list,
            index: accountPage,
            onSelected: selectAccount,
            total: total,
            money: amount,
            typeLabel: accountType,
            onManage: manage,
            hidden: hidden,
            onVisibility: () => pref('hidden', (!hidden).toString()),
            chart: accountLoading || accountFailed
                ? const SizedBox(height: 28)
                : BalanceHistoryChart(
                    key: ValueKey('chart-${selected?['id'] ?? 'all'}'),
                    points: balancePoints,
                    hidden: hidden,
                    compact: true,
                  ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Brand.screenX),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${s.thisMonth} · ${MaterialLocalizations.of(context).formatMonthYear(DateTime.now())}',
                style: TextStyle(color: c.muted, fontSize: 12),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final metric in [
                    (s.income, accIn, c.income),
                    (s.expense, accOut, c.expense),
                  ])
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: metric.$1 == s.income ? 6 : 0,
                          left: metric.$1 == s.expense ? 6 : 0,
                        ),
                        child: Panel(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                metric.$1,
                                style: TextStyle(color: c.muted, fontSize: 12),
                              ),
                              const SizedBox(height: 6),
                              OneLineAccountMoney(
                                accountLoading || accountFailed
                                    ? '—'
                                    : amount(metric.$2),
                                style: TextStyle(
                                  color: metric.$3,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (selected?['kind'] == 'Credit')
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: FinancialMetric(
                    label: s.availableCredit,
                    value: amount(
                      (_creditLimits[selected!['id']] ?? 0) -
                          (-(selected['balance'] as int)).clamp(0, 1 << 62),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (visibleAccounts.isEmpty)
          EmptyState(
            icon: Icons.account_balance_wallet_outlined,
            title: s.noAccountsYet,
            action: OutlinedButton(
              onPressed: () => form(account: true),
              child: Text(s.addAccount),
            ),
          )
        else ...[
          ...[
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Brand.screenX),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '$selectedName · ${s.history}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Brand.sectionTitle,
                        ),
                      ),
                      if (selected != null)
                        IconButton(
                          tooltip: s.manageAccount,
                          onPressed: () => manage(selected),
                          icon: const Icon(Icons.tune_outlined, size: 22),
                        ),
                      Flexible(
                        child: TextButton(
                          onPressed: () {
                            setState(() {
                              clearFilters();
                              filterAccount = selected?['id'];
                              tab = 1;
                            });
                            _loadTransactions();
                          },
                          child: Text(s.viewAll),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (accountLoading || accountFailed)
              AsyncContentPlaceholder(
                failed: accountFailed,
                onRetry: _loadSelected,
                child: const SizedBox(height: 240),
              )
            else if (accountEvents.isEmpty)
              EmptyState(
                icon: Icons.receipt_long_outlined,
                title: s.accountHistoryEmpty,
                padding: const EdgeInsets.symmetric(vertical: 16),
              )
            else ...[
              for (final e in accountEvents)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: FadeTransition(
                    opacity: historyFade,
                    child: entry(e, perspective: selected?['id'] as int?),
                  ),
                ),
              if (accountEvents.length == accountLimit)
                TextButton(
                  onPressed: () {
                    accountLimit += 12;
                    _loadSelected();
                  },
                  child: Text(s.loadMore),
                ),
            ],
          ],
        ],
      ],
    );
  }

  Widget _moreBody() {
    final c = Brand.colors(context);
    final hasAccounts = accounts.isNotEmpty;
    return ListView(
      key: const PageStorageKey('more'),
      padding: EdgeInsets.fromLTRB(0, 0, 0, Brand.bottomClearance(context)),
      children: [
        ScreenHeader(
          title: s.more,
          actions: [
            IconButton(
              tooltip: s.close,
              onPressed: () => setState(() => tab = 0),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Brand.screenX),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasAccounts) ...[
                _group(s.planning, [
                  _moreRow(
                    Icons.savings_outlined,
                    s.budgets,
                    () => open(
                      Budgets(db: db, category: categoryName, money: amount),
                    ),
                  ),
                  _moreRow(
                    Icons.handshake_outlined,
                    s.ious,
                    () => open(LendingPage(db: db, money: amount)),
                  ),
                  _moreRow(
                    Icons.calendar_month_outlined,
                    s.loans,
                    () => open(LoansPage(db: db, money: amount)),
                  ),
                  _moreRow(
                    Icons.category_outlined,
                    s.categories,
                    () => open(
                      GroupsPage(
                        db: db,
                        labels: false,
                        hidden: hidden,
                        category: categoryName,
                      ),
                    ),
                  ),
                  _moreRow(
                    Icons.label_outline_rounded,
                    s.labels,
                    () => open(
                      GroupsPage(
                        db: db,
                        labels: true,
                        hidden: hidden,
                        category: categoryName,
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 16),
                _group(s.insights, [
                  _moreRow(
                    Icons.analytics_outlined,
                    s.reports,
                    () => open(
                      Reports(
                        db: db,
                        accounts: accounts,
                        category: categoryName,
                        money: amount,
                      ),
                    ),
                  ),
                  _moreRow(
                    Icons.notifications_none_rounded,
                    s.notifications,
                    () => open(
                      AlertsPage(
                        db: db,
                        money: amount,
                        category: categoryName,
                        onChanged: refresh,
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 16),
              ] else
                Panel(
                  onTap: () => form(account: true),
                  child: Row(
                    children: [
                      Icon(Icons.add_circle_outline_rounded, color: c.muted),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          s.createFirstAccount,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: c.muted),
                    ],
                  ),
                ),
              _group(s.dataAndBackup, [
                _moreRow(
                  Icons.backup_outlined,
                  s.backupRestore,
                  () => open(BackupPage(db: db, onChanged: load)),
                ),
                _moreRow(
                  Icons.table_chart_outlined,
                  s.csvImportExport,
                  () => open(CsvPage(db: db, onChanged: refresh)),
                ),
                _moreRow(
                  Icons.health_and_safety_outlined,
                  s.dataHealth,
                  () => open(DataHealthPage(db: db)),
                ),
              ]),
              const SizedBox(height: 16),
              _group(s.settingsAndPrivacy, [
                _moreRow(
                  Icons.settings_outlined,
                  s.settings,
                  () => open(
                    SettingsPage(
                      db: db,
                      accounts: accounts,
                      hidden: hidden,
                      money: amount,
                      category: categoryName,
                      onChanged: refresh,
                    ),
                  ),
                ),
                _moreRow(Icons.info_outline_rounded, s.aboutPaisaro, _about),
              ]),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const PaisaroMark(size: 18),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      '${s.brand} $appVersion',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: c.muted),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _group(String title, List<Widget> rows) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHeader(title, padding: const EdgeInsets.fromLTRB(2, 4, 2, 8)),
      Panel(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              rows[i],
              if (i < rows.length - 1)
                Divider(
                  height: 1,
                  indent: 58,
                  color: Brand.colors(context).border,
                ),
            ],
          ],
        ),
      ),
    ],
  );

  Widget _moreRow(IconData icon, String title, VoidCallback onTap) {
    final c = Brand.colors(context);
    return Semantics(
      button: true,
      label: title,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              GlassIcon(icon, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 20, color: c.muted),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _about() async {
    await showPaisaroSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PaisaroMark(size: 66),
            const SizedBox(height: 14),
            Text(s.brand, style: Theme.of(ctx).textTheme.headlineMedium),
            Text(
              '${s.version} $appVersion',
              style: TextStyle(fontSize: 12, color: Brand.colors(ctx).muted),
            ),
            const SizedBox(height: 16),
            Text(
              s.aboutBody,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: Brand.colors(ctx).muted,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(s.close),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------------------- build
  @override
  Widget build(BuildContext context) {
    ref.watch(language);
    final titles = [s.home, s.accounts, s.reports, s.search];
    final icons = [
      Icons.home_outlined,
      Icons.account_balance_wallet_outlined,
      Icons.bar_chart_outlined,
      Icons.search_outlined,
    ];

    final Widget body;
    if (loadFailed) {
      body = FullScreenMessage(
        icon: Icons.error_outline_rounded,
        title: s.retry,
        message: s.failed,
        action: FilledButton(onPressed: refresh, child: Text(s.retry)),
      );
    } else if (!ready) {
      body = Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            strokeWidth: 2.6,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      );
    } else if (welcomeNeeded) {
      body = ProfilePage(
        db: db,
        onContinue: () async {
          if (mounted) setState(() => welcomeNeeded = false);
          await refresh();
        },
      );
    } else {
      visitedTabs.add(tab);
      body = SelectionFade(
        selection: tab,
        child: IndexedStack(
          index: tab,
          children: [
            _homeBody(),
            visitedTabs.contains(1)
                ? SelectionFade(
                    selection: dataRevision,
                    child: _transactionsBody(),
                  )
                : const SizedBox.shrink(),
            visitedTabs.contains(2) ? _accountsBody() : const SizedBox.shrink(),
            visitedTabs.contains(3) ? _moreBody() : const SizedBox.shrink(),
            visitedTabs.contains(4)
                ? Reports(
                    db: db,
                    accounts: accounts,
                    money: amount,
                    category: categoryName,
                    revision: dataRevision,
                  )
                : const SizedBox.shrink(),
            visitedTabs.contains(5)
                ? SearchDiscoveryPage(
                    db: db,
                    hidden: hidden,
                    revision: dataRevision,
                    accounts: accounts,
                    categories: categories,
                    labels: labels,
                    categoryName: categoryName,
                    eventType: eventType,
                    onTransaction: details,
                    onViewAll: _allDiscoveryTransactions,
                  )
                : const SizedBox.shrink(),
          ],
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Brand.systemBars(Theme.of(context).brightness),
      child: PopScope(
        canPop: tab == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && tab != 0) setState(() => tab = 0);
        },
        child: Scaffold(
          extendBody: false,
          body: SafeArea(top: !welcomeNeeded, bottom: false, child: body),
          bottomNavigationBar: !ready || welcomeNeeded
              ? null
              : GlassNavigation(
                  opaque: opaqueNavigation || lowMemoryDevice,
                  index: switch (tab) {
                    2 => 1,
                    4 => 2,
                    1 || 5 => 3,
                    _ => 0,
                  },
                  titles: titles,
                  icons: icons,
                  onSelect: (v) => setState(() => tab = [0, 2, 4, 5][v]),
                  onAdd: () => form(),
                  addLabel: s.addTransaction,
                ),
        ),
      ),
    );
  }

  /// Credit limits are loaded lazily so the account carousel can show real
  /// utilisation without an extra query per frame.
  final Map<int, int> _creditLimits = {};
}
