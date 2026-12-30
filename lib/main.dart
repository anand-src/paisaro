import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'app/design.dart';
import 'app/account_widgets.dart';
import 'app/app_version.dart';
import 'app/flows.dart';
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
import 'app/opening.dart';
import 'app/prefs.dart';
import 'app/settings.dart';
import 'l10n/app_localizations.dart';
import 'l10n/home_greeting.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import 'core/database.dart';
import 'core/money.dart';
import 'core/finance_insights.dart';
import 'app/profile.dart';
import 'app/welcome.dart';
import 'app/accounts.dart';
import 'app/selection_fade.dart';

final ledger = Provider((ref) => Ledger());
final routerProvider = Provider((ref) {
  final router = GoRouter(
    routes: [GoRoute(path: '/', builder: (_, _) => const Book())],
  );
  ref.onDispose(router.dispose);
  return router;
});

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  startupLedgerReady.value = false;
  startupResolvedSkin.value = null;
  // Resolved before the first frame so a saved Cobalt choice is never shown
  // as Ruby while the ledger opens. Null means unresolved, not absent.
  final startupSkin = await StartupSkinHint.read();
  LicenseRegistry.addLicense(() async* {
    for (final (family, file) in [
      ('Inter', 'Inter-OFL.txt'),
      ('Noto Sans Devanagari', 'NotoSansDevanagari-OFL.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        family,
      ], await rootBundle.loadString('assets/fonts/$file'));
    }
  });
  registerGlassLicences();
  runApp(ProviderScope(child: Paisaro(startupSkin: startupSkin)));
}

class Paisaro extends ConsumerWidget {
  const Paisaro({super.key, this.startupSkin});
  final GlassSkin? startupSkin;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (ctx) => AppLocalizations.of(ctx).brand,
      debugShowCheckedModeBanner: false,
      routerConfig: ref.watch(routerProvider),
      theme: Brand.theme(Brightness.light, skin: ref.watch(glassSkin)),
      darkTheme: Brand.theme(Brightness.dark, skin: ref.watch(glassSkin)),
      themeMode: ref.watch(appearance),
      locale: Locale(ref.watch(language)),
      supportedLocales: const [Locale('en'), Locale('hi')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, child) {
        final content = LockGate(child: child ?? const SizedBox.shrink());
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: Brand.systemBars(Theme.of(context).brightness),
          child: GlassScope(
            skin: ref.watch(glassSkin),
            brightness: Theme.of(context).brightness,
            child: StartupGate(
              initialSkin: startupSkin,
              child: GlassCanvas(bare: true, child: content),
            ),
          ),
        );
      },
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
  String? _photoSource;
  Uint8List? _profilePhoto;

  void _updatePhoto(String? source) {
    if (_photoSource == source) return;
    _photoSource = source;
    _profilePhoto = null;
    if (source == null || source.isEmpty) return;
    try {
      _profilePhoto = base64Decode(source);
    } on FormatException {
      // A damaged thumbnail must not block access to Home.
    }
  }

  String? filterKind;
  int? filterAccount, filterCategory, filterLabel;
  int? filterMinimum, filterMaximum;
  HistoryOrder historyOrder = HistoryOrder.newest;
  DateTimeRange? range;

  int tab = 0, total = 0, spent = 0, earned = 0, limit = 30, unread = 0;
  int transactionsOrigin = 0;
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
      schemaTooNew = false,
      opaqueNavigation = false;
  int loadVersion = 0;
  int dataRevision = 0, transactionVersion = 0;
  bool transactionsLoading = false, transactionsFailed = false;
  bool welcomeNeeded = false;
  final _accountCache =
      <(int?, int, int), ((int, int), List<BalancePoint>, List<RowData>)>{};
  final accountRevision = ValueNotifier<int>(0);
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
    accountRevision.dispose();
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
    final attempt = ++_refreshAttempt;
    try {
      await load();
    } catch (error, stack) {
      // The message is deliberately not logged: SQL and driver errors can
      // embed ledger values. The stage and the type identify the failure.
      if (!kReleaseMode) {
        debugPrint(
          'Paisaro: load failed at stage "$_loadStage" '
          '(${error.runtimeType})\n$stack',
        );
      }
      if (!mounted || attempt != _refreshAttempt) return;
      if (ready) {
        // Keep the last good dashboard; a transient refresh error must not
        // replace readable data with a full-screen error.
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.loadFailedTitle),
            action: SnackBarAction(label: s.retry, onPressed: refresh),
          ),
        );
        return;
      }
      setState(() {
        loadFailed = true;
        schemaTooNew = error is SchemaTooNewException;
      });
      // Release the opening into the existing safe error flow.
      startupLedgerReady.value = true;
    }
  }

  int _refreshAttempt = 0;
  String _loadStage = 'start';

  Future<void> load() async {
    final version = ++loadVersion;
    selectedVersion++;
    _loadStage = 'transactions';
    final historyLoad = _loadTransactions();
    _loadStage = 'labels';
    final allLabels = await db.rows('SELECT * FROM labels ORDER BY name');
    final now = DateTime.now();
    _loadStage = 'summary';
    final (a, currentTotal, summary) = await db
        .transaction<(List<RowData>, int, (int, int))>(() async {
          final rows = await db.accountBalances(now);
          final total = await db.eligibleBalance(now);
          final flow = await db.monthlyCashFlow(now);
          return (rows, total, flow);
        });
    _loadStage = 'recent history';
    final latest = await db.history(limit: 31);
    _loadStage = 'categories';
    final c = await db.rows('SELECT * FROM categories ORDER BY id');
    _loadStage = 'settings';
    final prefs = {
      for (final r in await db.rows('SELECT key,value FROM settings'))
        r['key']: r['value'],
    };
    final firstLaunch =
        a.isEmpty && (prefs.isEmpty || prefs['welcome_completed'] == 'false');
    if (prefs['welcome_completed'] != 'true' && !firstLaunch) {
      await db.setting('welcome_completed', 'true');
    }
    _loadStage = 'alerts';
    final alertRows = await db.rows(
      'SELECT COUNT(*) n FROM alerts WHERE active=1 AND seen=0',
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
    ref.read(language.notifier).change(prefs['language'] == 'hi' ? 'hi' : 'en');
    ref
        .read(appearance.notifier)
        .change(
          ThemeMode.values.firstWhere(
            (mode) => mode.name == prefs['theme'],
            orElse: () => ThemeMode.system,
          ),
        );
    final skin = prefs['glass_skin'] == 'cobalt'
        ? GlassSkin.cobalt
        : GlassSkin.ruby;
    ref.read(glassSkin.notifier).change(skin);
    // Releases a neutral opening that was waiting for the real saved choice.
    startupResolvedSkin.value = skin;
    // Keep the startup mirror aligned with the committed setting. This is a
    // mirror, never an independent preference.
    unawaited(StartupSkinHint.write(skin));
    setState(() {
      recent = latest;
      categories = c;
      labels = allLabels;
      ready = true;
      welcomeNeeded = firstLaunch;
      dataRevision++;
      _accountCache.clear();
      loadFailed = false;
      schemaTooNew = false;
      hidden = prefs['hidden'] == 'true';
      profileName = (prefs['profile_name'] as String? ?? '').trim();
      _updatePhoto(prefs['profile_photo'] as String?);
      opaqueNavigation = prefs['opaque_navigation'] == 'true';
      unread = alertRows.first['n'] as int;
      total = currentTotal;
      earned = summary.$1;
      spent = summary.$2;
    });
    // Home is ready from the data above; account history and the full
    // transaction list have their own loading states and need not hold it up.
    startupLedgerReady.value = true;
    _loadStage = 'account history';
    await Future.wait([historyLoad, _loadSelected()]);
    if (!mounted || version != loadVersion) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && pages.hasClients && pages.page?.round() != accountPage) {
        pages.jumpToPage(accountPage);
      }
    });
    if (prefs.keys.any((key) => key.toString().startsWith('notify_'))) {
      _loadStage = 'reminder sync';
      try {
        await syncAlerts(db, s);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(s.failed)));
        }
      }
    }
    _loadStage = 'done';
  }

  void _updateAccounts(VoidCallback update) {
    if (!mounted) return;
    update();
    accountRevision.value++;
  }

  Future<void> _loadSelected() async {
    if (!mounted) return;
    final selected = selectedAccount;
    final selectedId = selected?['id'];
    final version = ++selectedVersion;
    final now = DateTime.now();
    final key = (selectedId as int?, accountLimit, Ledger.endOfDay(now));
    final cached = _accountCache[key];
    if (cached == null) {
      _updateAccounts(() {
        accountLoading = true;
        accountFailed = false;
      });
    }
    try {
      final result =
          cached ??
          await db.transaction<((int, int), List<BalancePoint>, List<RowData>)>(
            () async {
              final sums = selected == null
                  ? await db.monthlyCashFlow(now)
                  : await db.accountCashFlow(selected, now);
              final points = selected == null
                  ? await db.allAccountsBalanceHistory(now)
                  : await db.accountBalanceHistory(selected, now);
              final rows = await db.history(account: key.$1, limit: key.$2);
              return (sums, points, rows);
            },
          );
      final (sums, points, rows) = result;
      if (!mounted ||
          version != selectedVersion ||
          selectedAccount?['id'] != selectedId) {
        return;
      }
      _accountCache.remove(key);
      _accountCache[key] = result;
      if (_accountCache.length > 3) {
        _accountCache.remove(_accountCache.keys.first);
      }
      _updateAccounts(() {
        accountEvents = rows;
        accIn = sums.$1;
        accOut = sums.$2;
        balancePoints = points;
        accountLoading = false;
        accountFailed = false;
      });
      historyFade.forward(
        from: tab == 2 && !MediaQuery.disableAnimationsOf(context) ? .65 : 1,
      );
    } catch (_) {
      if (mounted && version == selectedVersion) {
        _updateAccounts(() {
          accountLoading = false;
          accountFailed = true;
        });
      }
    }
  }

  void selectAccount(int index) {
    if (index < 0 || index >= visibleAccounts.length) return;
    if (index == accountPage) return;
    HapticFeedback.selectionClick();
    _updateAccounts(() {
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
  void _openBudgetExpense(int categoryId) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    form(initialKind: 'expense', initialCategory: categoryId);
  }

  Future<void> form({
    int? payCard,
    bool account = false,
    RowData? event,
    bool duplicate = false,
    int? initialAccount,
    int? initialCategory,
    String? initialKind,
  }) async {
    FocusScope.of(context).unfocus();
    if (account) {
      await _openAccountForm();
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
    final media = MediaQuery.of(context);
    bool posted = false;
    RowData? viewSaved;
    Widget composer() => TransactionComposer(
      onPosted: () => posted = true,
      onViewSaved: (row) => viewSaved = row,
      db: db,
      accounts: accounts,
      categories: categories,
      labels: labels,
      onCategoriesChanged: (rows) {
        if (mounted) setState(() => categories = rows);
      },
      onLabelsChanged: (rows) {
        if (mounted) setState(() => labels = rows);
      },
      event: event,
      duplicate: duplicate,
      payCard: payCard,
      hidden: hidden,
      category: categoryName,
      initialAccount: initialAccount,
      initialCategory: initialCategory,
      initialKind: initialKind,
    );
    final saved = await showPaisaroSheet<bool>(
      context: context,
      useSafeArea: false,
      dragHandle: false,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(),
      // The modal removes the status-bar padding when useSafeArea is false;
      // restore only that padding, keeping live keyboard insets so the sheet
      // resizes while typing.
      builder: (ctx) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(padding: media.padding),
        child: composer(),
      ),
    );
    if ((posted || saved == true) && mounted) {
      await refresh();
      if (mounted && viewSaved != null) {
        await details(viewSaved!);
      } else if (mounted) {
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

  Future<bool> confirmTransaction(RowData row) async {
    final kind = row['kind'] as String;
    final value = row['amount'] as int;
    final accountName = row['account'] as String? ?? '';
    final source = accounts.where((a) => a['id'] == row['source']).firstOrNull;
    final balance = source?['balance'] as int?;
    final owner = source?['bank_id'] ?? source?['id'];
    final deltas = await db.query(
      'SELECT SUM(delta) delta FROM entries WHERE event=? AND account=?',
      [row['id'], owner],
    );
    if (!mounted) return false;
    final delta = deltas.firstOrNull?['delta'] as int?;
    final after = balance == null || delta == null
        ? null
        : (row['stamp'] as int) >= Ledger.endOfDay(DateTime.now())
        ? balance
        : balance - delta;
    final result = await showPaisaroSheet<bool>(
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
              children: [
                Row(
                  children: [
                    const SizedBox(width: 40),
                    Expanded(
                      child: Text(
                        s.deleteTransaction,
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
                      onTap: () => Navigator.pop(ctx, false),
                      child: GlassPanel(
                        radius: 22,
                        light: true,
                        padding: const EdgeInsets.all(9),
                        child: const Icon(Icons.close_rounded, size: 20),
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        const SizedBox(height: 20),
                        Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Brand.expenseOf(context)
                                .withValues(alpha: .18),
                            border: Border.all(
                              color: Brand.expenseOf(context)
                                  .withValues(alpha: .5),
                            ),
                          ),
                          child: Icon(
                            Icons.delete_outline_rounded,
                            size: 42,
                            color: Brand.expenseOf(context),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          categoryName(
                            row['title'] as String? ?? eventType(kind),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: glassText(18, weight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          amount(value),
                          style: glassText(30, weight: FontWeight.w600),
                        ),
                        const SizedBox(height: 16),
                        GlassPanel(
                          light: true,
                          radius: 23,
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              GlassCell(
                                title: s.account,
                                icon: 'g9ae5c2526',
                                value: accountName,
                                compact: true,
                              ),
                              GlassCell(
                                title: s.date,
                                icon: 'g6268583ae',
                                value: MaterialLocalizations.of(context)
                                    .formatMediumDate(
                                      DateTime.fromMillisecondsSinceEpoch(
                                        row['stamp'] as int,
                                      ),
                                    ),
                                compact: true,
                              ),
                              if (balance != null)
                                GlassCell(
                                  title: s.currentBalance,
                                  icon: 'g2be51ad64',
                                  value: amount(balance),
                                  compact: true,
                                ),
                              if (after != null)
                                GlassCell(
                                  title: s.balanceAfter,
                                  icon: 'g3f5074f78',
                                  value: amount(after),
                                  compact: true,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: GlassAction(
                        text: s.cancel,
                        onPressed: () => Navigator.pop(ctx, false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GlassAction(
                        text: s.delete,
                        danger: true,
                        onPressed: () => Navigator.pop(ctx, true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return result ?? false;
  }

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
      dragHandle: false,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(),
      builder: (_) => TransactionDetailsSheet(
        categoryIcon: meta == null
            ? null
            : categoryIconFor(
                meta['name'],
                meta['icon'],
                Theme.of(context).colorScheme,
              ),
        categoryArtwork: meta?['artwork'],
        categorySymbol: meta?['symbol'],
        categoryTint: meta?['tint'] is int
            ? Color(meta!['tint'])
            : meta == null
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
      if (await confirmTransaction(row)) {
        await db.remove(row['id']);
        await refresh();
      }
    } else if (action == 'edit' || action == 'copy') {
      await form(event: row, duplicate: action == 'copy');
    }
  }

  Future<void> manage(RowData row) async {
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
    final action = await _pushPage<String>(
      AccountManager(
        row: row,
        card: card,
        hasEntries: hasEntries,
        linkedBank: linkedBank,
        linkedCount: linkedCount,
        hidden: hidden,
        money: amount,
        accountType: accountType,
        onSave: (name, archived, included, preferred, icon, color) async {
          final duplicate = accounts.any(
            (a) =>
                a['id'] != row['id'] &&
                (a['name'] as String).toLowerCase() == name.toLowerCase(),
          );
          if (duplicate) {
            return s.checkTheAmountAndSelectionsAccountNamesMustBeUnique;
          }
          try {
            await db.updateAccount(
              row['id'],
              name,
              archived: archived,
              included: included,
              preferred: preferred,
              icon: icon,
              color: color,
            );
          } catch (_) {
            return s.failed;
          }
          await refresh();
          return null;
        },
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'editDetails') {
      await _openAccountForm(row: row, card: card);
      return;
    }
    if (action == 'pay') {
      await _openBillPayment(row);
      return;
    }
    if (action == 'payments') {
      await open(
        CardPaymentsPage(
          db: db,
          account: row,
          money: amount,
          hidden: hidden,
          onStatement: () async {
            final changed = await _pushPage<bool>(
              CardStatementPage(
                db: db,
                account: row,
                card: card ?? const {},
                money: amount,
                hidden: hidden,
                category: categoryName,
                onPay: () => _openBillPayment(row),
              ),
            );
            if (changed == true && mounted) Navigator.pop(context, true);
          },
        ),
      );
      return;
    }
    if (action == 'history') {
      _openAccountHistory(row);
      return;
    }
    if (action == 'archive') {
      await _openArchivedAccounts();
      return;
    }
    if (action == 'link') {
      await _openAccountDetails(row);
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
    }
  }

  Future<T?> _pushPage<T>(Widget page) =>
      Navigator.push<T>(context, MaterialPageRoute(builder: (_) => page));

  Future<RowData?> _cardFor(RowData row) async =>
      (await db.rows('SELECT * FROM cards WHERE account=${row['id'] as int}'))
          .firstOrNull;

  Future<void> _openAccountDetails(RowData row) async {
    if (row['kind'] == 'Credit') {
      await _openCard(row);
      return;
    }
    final entries = await db.history(account: row['id'] as int, limit: 5);
    final (income, expense) = await db.accountCashFlow(row, DateTime.now());
    if (!mounted) return;
    await open(
      AccountDetailsPage(
        linkedIds: {
          for (final a in accounts)
            if (a['bank_id'] == row['id']) a['id'] as int,
        },
        row: row,
        entries: entries,
        income: income,
        expense: expense,
        hidden: hidden,
        money: amount,
        eventType: eventType,
        category: categoryName,
        typeLabel: accountType,
        onAdd: () {
          Navigator.pop(context);
          form(initialAccount: row['id'] as int);
        },
        onTransfer: () {
          Navigator.pop(context);
          form(initialAccount: row['id'] as int, initialKind: 'transfer');
        },
        onHistory: () {
          Navigator.pop(context);
          _openAccountHistory(row);
        },
        onEdit: () async {
          final card = await _cardFor(row);
          if (!mounted) return;
          Navigator.pop(context);
          await _openAccountForm(row: row, card: card);
        },
        onManage: () {
          Navigator.pop(context);
          manage(row);
        },
        onViewAll: () {
          Navigator.pop(context);
          _openAccountHistory(row);
        },
        onEntry: details,
      ),
    );
  }

  void _openAccountHistory(RowData row) {
    setState(() {
      clearFilters();
      filterAccount = row['id'];
      transactionsOrigin = 2;
      tab = 1;
    });
    _loadTransactions();
  }

  Future<void> _chooseAccountType() async {
    String? choice;
    await open(
      AccountTypePage(
        onType: (kind) {
          choice = kind;
          Navigator.pop(context);
        },
        onLinkUPI: () {
          choice = 'link:UPI';
          Navigator.pop(context);
        },
        onLinkDebit: () {
          choice = 'link:Debit';
          Navigator.pop(context);
        },
        onCreditCard: () {
          choice = 'Credit';
          Navigator.pop(context);
        },
      ),
    );
    if (!mounted || choice == null) return;
    final value = choice!;
    if (value.startsWith('link:')) {
      await _openAccountForm(initialKind: value.substring(5), linkMode: true);
    } else {
      await _openAccountForm(initialKind: value);
    }
  }

  Future<void> _openAccountForm({
    RowData? row,
    RowData? card,
    String? initialKind,
    bool linkMode = false,
  }) async {
    await open(
      AccountComposer(
        db: db,
        accounts: accounts,
        row: row,
        card: card,
        initialKind: initialKind,
        linkMode: linkMode,
        hidden: hidden,
      ),
    );
  }

  Future<String?> _setArchived(RowData row, bool archived) async {
    try {
      await db.updateAccount(
        row['id'] as int,
        row['name'] as String,
        archived: archived,
        included: row['included'] == 1,
        preferred: archived ? false : row['preferred'] == 1,
        icon: row['icon'] as int?,
        color: row['color'] as int?,
        holder: row['holder'] as String? ?? '',
        lastFour: row['last_four'] as String? ?? '',
        currency: row['currency'] as String? ?? 'INR',
        accent: row['accent'] as int?,
      );
      await refresh();
      return null;
    } catch (_) {
      return s.failed;
    }
  }

  Future<void> _openArchivedAccounts() async {
    final chosen = selectedAccount;
    final active = chosen?['archived'] == 0
        ? chosen
        : visibleAccounts.where((a) => a['archived'] == 0).firstOrNull;
    await open(
      ArchivedAccountsPage(
        archived: accounts.where((a) => a['archived'] == 1).toList(),
        active: active,
        accountType: accountType,
        money: amount,
        onArchive: _setArchived,
      ),
    );
  }

  Future<void> _openCard(RowData row) async {
    final card = await _cardFor(row);
    if (!mounted) return;
    if (card == null) {
      await _openAccountForm(row: row);
      return;
    }
    await open(
      CreditCardPage(
        account: row,
        card: card,
        money: amount,
        hidden: hidden,
        onEdit: () async {
          Navigator.pop(context);
          await _openAccountForm(row: row, card: card);
        },
        onPayments: () async {
          final changed = await _pushPage<bool>(
            CardPaymentsPage(
              db: db,
              account: row,
              money: amount,
              hidden: hidden,
              onStatement: () async {
                final changed = await _pushPage<bool>(
                  CardStatementPage(
                    db: db,
                    account: row,
                    card: card,
                    money: amount,
                    hidden: hidden,
                    category: categoryName,
                    onPay: () => _openBillPayment(row),
                  ),
                );
                if (changed == true && mounted) Navigator.pop(context, true);
              },
            ),
          );
          if (changed == true && mounted) Navigator.pop(context, true);
        },
        onStatement: () async {
          final changed = await _pushPage<bool>(
            CardStatementPage(
              db: db,
              account: row,
              card: card,
              money: amount,
              hidden: hidden,
              category: categoryName,
              onPay: () => _openBillPayment(row),
            ),
          );
          if (changed == true && mounted) Navigator.pop(context, true);
        },
        onPay: () => _openBillPayment(row),
      ),
    );
  }

  Future<void> _openBillPayment(RowData row) async {
    final paid = await _pushPage<bool>(
      PayCardBillPage(
        db: db,
        account: row,
        accounts: accounts,
        money: amount,
        hidden: hidden,
      ),
    );
    if (paid == true && mounted) {
      await refresh();
      if (mounted) Navigator.pop(context, true);
    }
  }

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
    final draft = await Navigator.push<FilterDraft>(
      context,
      MaterialPageRoute(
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
    if (_routeOpen) return;
    _routeOpen = true;
    try {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    } finally {
      _routeOpen = false;
    }
    if (mounted) await refresh();
  }

  bool _routeOpen = false;

  // --------------------------------------------------------------- widgets
  Widget entry(RowData e, {int? perspective, bool preferCategory = false}) {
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
      preferCategory: preferCategory,
      hidden: hidden,
      categoryName: categoryName,
      eventType: eventType,
      amountOverride: transfer && perspective != null ? shown : null,
      onTap: () => details(e),
    );
  }

  Widget _avatar(double size) {
    final photo = _profilePhoto;
    final fallback = profileName.isEmpty
        ? const Icon(Icons.person_outline, size: 22)
        : Text(
            _profileInitials(),
            style: glassText(16, weight: FontWeight.w600),
          );
    if (photo == null) return fallback;
    return ClipOval(
      child: Image.memory(
        photo,
        width: size,
        height: size,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => Center(child: fallback),
      ),
    );
  }

  Widget _homeHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Brand.screenX, 10, Brand.screenX, 8),
      child: Row(
        children: [
          SizedBox(
            width: 82,
            child: Align(
              alignment: Alignment.centerLeft,
              child: GlassPanel(
                radius: 26,
                light: true,
                padding: EdgeInsets.zero,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  tooltip: s.editProfile,
                  onPressed: () => open(ProfilePage(db: db)),
                  icon: _avatar(46),
                ),
              ),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.center,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Paisaro',
                  style: glassText(
                    21,
                    family: 'Sora',
                    weight: FontWeight.w600,
                    spacing: -.85,
                  ),
                ),
              ),
            ),
          ),
          GlassPanel(
            radius: 26,
            light: true,
            padding: EdgeInsets.zero,
            child: SizedBox(
              height: 42,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints.tightFor(
                      width: 38,
                      height: 42,
                    ),
                    padding: EdgeInsets.zero,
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
                    icon: const Icon(Icons.settings_outlined, size: 20),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints.tightFor(
                      width: 38,
                      height: 42,
                    ),
                    padding: EdgeInsets.zero,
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
                      child: const Icon(
                        Icons.notifications_none_rounded,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _balanceHero() => _glassBalanceHero();

  (String, String) _splitMoney(int paise) {
    final text = rupees(paise).replaceAll('₹', '').trim();
    final dot = text.indexOf('.');
    return dot < 0 ? (text, '') : (text.substring(0, dot), text.substring(dot));
  }

  Future<void> _openBalanceOverview() async {
    await open(
      BalanceOverviewPage(
        accounts: visibleAccounts,
        total: total,
        hidden: hidden,
        money: amount,
        points: balancePoints,
        income: earned,
        expense: spent,
        selectedAccountId: selectedAccountId,
        onSelectAccount: (id) => setState(() => selectedAccountId = id),
        onToggleHidden: (value) => pref('hidden', value.toString()),
      ),
    );
  }

  Widget _glassBalanceHero() {
    final negative = total < 0;
    final (whole, fraction) = hidden ? ('••••', '') : _splitMoney(total.abs());
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 10),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  s.totalBalance,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: Brand.colors(context).muted,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: hidden ? s.showAmounts : s.hideAmounts,
                onPressed: () => pref('hidden', (!hidden).toString()),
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
          Align(
            key: const ValueKey('home-balance'),
            alignment: Alignment.center,
            child: GlassTap(
              label: s.overview,
              onTap: _openBalanceOverview,
              child: GlassAmount(
                whole: whole,
                fraction: fraction,
                spoken: hidden ? s.totalBalance : rupees(total),
                symbol: hidden
                    ? ''
                    : negative
                    ? '−₹'
                    : '₹',
                home: true,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _glassAccountRow() {
    final selected = selectedAccount;
    final name = selected?['name'] as String? ?? s.allAccounts;
    final balance = selected?['balance'] as int? ?? total;
    // Phase 9G.1: the hero already shows the combined total. Repeating the
    // identical amount here is duplication when there is a single account
    // (or the selection is the combined total), so the row then carries
    // only the account identity. With several accounts the selected
    // account's own balance is useful context and stays.
    final showAmount =
        visibleAccounts.length > 1 && selected != null && balance != total;
    final accountIcon = selected?['icon'] is int
        ? AccountCardView.icons[(selected!['icon'] as int).clamp(0, 4)]
        : Icons.account_balance_outlined;
    final scope = GlassScope.of(context);
    final accent = scope.skin.accent;
    final base = scope.light ? scope.lightCanvas : const Color(0xFF101017);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: scope.light
              ? accent.withValues(alpha: .38)
              : Colors.white.withValues(alpha: .267),
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              accent.withValues(alpha: scope.light ? .28 : .60),
              base,
            ),
            Color.alphaBlend(accent.withValues(alpha: .09), base),
          ],
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => setState(() => tab = 2),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
          child: Row(
            children: [
              Icon(accountIcon, size: 19),
              const SizedBox(width: 9),
              Expanded(
                child: AccountValueRow(
                  info: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  value: showAmount ? amount(balance) : '',
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _glassQuickActions() {
    final actions = <Widget>[
      _glassQuickAction(
        glyph: 'g60349fae8',
        label: s.budgets,
        filled: true,
        onTap: () => open(
          Budgets(
            db: db,
            category: categoryName,
            money: amount,
            onAddExpense: _openBudgetExpense,
          ),
        ),
      ),
      _glassQuickAction(
        glyph: 'g4267efef9',
        label: s.localeName == 'en' ? 'Lending' : s.ious,
        onTap: () => open(LendingPage(db: db, money: amount)),
      ),
      _glassQuickAction(
        glyph: 'gb8a913d5d',
        label: s.localeName == 'en' ? 'EMI' : s.loans,
        onTap: () => open(LoansPage(db: db, money: amount)),
      ),
      _glassQuickAction(
        glyph: 'gf3a44eace',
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
      _glassQuickAction(
        glyph: 'g29db1a390',
        label: s.more,
        onTap: () => setState(() => tab = 3),
      ),
    ];
    return GlassPanel(
      radius: 26,
      light: true,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [for (final action in actions) Expanded(child: action)],
      ),
    );
  }

  Widget _glassQuickAction({
    required String glyph,
    required String label,
    required VoidCallback onTap,
    bool filled = false,
  }) => Semantics(
    button: true,
    label: label,
    onTap: onTap,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 47,
              height: 47,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled
                    ? null
                    : GlassScope.of(context).light
                    ? GlassScope.of(context).skin.accent.withValues(alpha: .10)
                    : Colors.white.withValues(alpha: .10),
                gradient: filled
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color.lerp(
                            GlassScope.of(context).skin.accent,
                            Colors.white,
                            .24,
                          )!,
                          GlassScope.of(context).skin.accent,
                          Color.alphaBlend(
                            GlassScope.of(context).skin.accent
                                .withValues(alpha: .83),
                            const Color(0xFF050508),
                          ),
                        ],
                      )
                    : null,
                border: Border.all(
                  color: GlassScope.of(context).light
                      ? const Color(0x1a1c1822)
                      : Colors.white24,
                ),
                boxShadow: filled
                    ? [
                        BoxShadow(
                          color: GlassScope.of(context).skin.accent
                              .withValues(alpha: .24),
                          blurRadius: 22,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: GlassGlyph(
                  glyph,
                  size: 22,
                  color: filled ? Colors.white : GlassScope.of(context).link,
                ),
              ),
            ),
            const SizedBox(height: 7),
            Text(
              label,
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: 1.35),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: Brand.colors(context).muted,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  /// Current-month cash flow on Home. Earned/spent are this month's
  /// integer-paise income/expense magnitudes ([Ledger.monthlyCashFlow]),
  /// the same scope and eligibility as Monthly Reports for all accounts.
  /// The whole card is one tap target opening a fresh Monthly Reports page;
  /// its new state always starts on the current month with no stale account
  /// filter, and Back pops to the preserved Home scroll position.
  Widget _glassCashFlow() {
    final totalFlow = earned.abs() + spent.abs();
    final showRatio = totalFlow > 0 && !hidden;
    Widget metric(IconData icon, String label, int value, Color color) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 13, color: color),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                amount(value),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ],
        );
    final income = metric(
      Icons.arrow_upward_rounded,
      s.income,
      earned,
      Brand.incomeOf(context),
    );
    final expense = metric(
      Icons.arrow_downward_rounded,
      s.expenses,
      spent,
      Brand.expenseOf(context),
    );
    return GlassTap(
      label:
          '${s.cashFlow}, ${s.income} ${amount(earned)}, '
          '${s.expenses} ${amount(spent)}',
      onTap: () => open(
        Reports(
          db: db,
          accounts: accounts,
          category: categoryName,
          money: amount,
        ),
      ),
      child: GlassPanel(
        radius: 23,
        light: true,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: LayoutBuilder(
          builder: (context, box) {
            // Two equal columns with a subtle divider; stack with a
            // 12-pixel gap when very large amounts would not fit legibly.
            final metrics = box.maxWidth < 300
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [income, const SizedBox(height: 12), expense],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: income),
                      Container(
                        width: 1,
                        height: 38,
                        margin: const EdgeInsets.symmetric(horizontal: 14),
                        color: GlassScope.of(context).hairline,
                      ),
                      Expanded(child: expense),
                    ],
                  );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(13),
                        color: GlassScope.of(context).light
                            ? const Color(0x0d1c1822)
                            : Colors.white.withValues(alpha: .08),
                        border: Border.all(
                          color: GlassScope.of(context).hairline,
                        ),
                      ),
                      child: const Icon(Icons.trending_up_rounded, size: 20),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        '${MaterialLocalizations.of(context).formatMonthYear(DateTime.now()).replaceAll(RegExp(r'\s*\d{4}$'), '')} ${s.cashFlow}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.chevron_right,
                      color: Brand.colors(context).muted,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                metrics,
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    height: 5,
                    width: double.infinity,
                    child: ColoredBox(
                      color: showRatio
                          ? Brand.expenseOf(context)
                          : GlassScope.of(context).hairline,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: showRatio ? earned.abs() / totalFlow : 0,
                          heightFactor: 1,
                          child: ColoredBox(color: Brand.incomeOf(context)),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// One Home feed row: the shared reference row (category icon, category
  /// title, account · note subtitle, signed amount). The day heading above
  /// the group identifies the date; tapping opens the full details.
  Widget _homeEntry(RowData e) => entry(e, preferCategory: true);

  Widget _homeBody() => DailyHomeFeed(
    db: db,
    revision: dataRevision,
    initial: recent,
    title: s.recentTransactions,
    row: _homeEntry,
    onViewAll: () {
      setState(() {
        clearFilters();
        transactionsOrigin = 0;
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
              _balanceHero(),
              const SizedBox(height: 4),
              _glassAccountRow(),
              const SizedBox(height: 12),
              _glassQuickActions(),
              const SizedBox(height: 12),
              _glassCashFlow(),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ],
    ),
  );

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
    final children = <Widget>[
      if (!groupByDate)
        ...events.map((e) => entry(e, perspective: filterAccount)),
    ];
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
            ],
          ),
        ),
      );
      final rows = <Widget>[
        for (var i = 0; i < group.value.length; i++) ...[
          if (i > 0) Divider(height: 1, color: GlassScope.of(context).hairline),
          entry(
            group.value[i],
            perspective: filterAccount,
            preferCategory: true,
          ),
        ],
      ];
      children.add(
        GlassPanel(
          light: true,
          radius: 23,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          child: Column(children: rows),
        ),
      );
    }

    return ListView(
      key: const PageStorageKey('transactions'),
      padding: EdgeInsets.fromLTRB(0, 0, 0, Brand.bottomClearance(context)),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
          child: Row(
            children: [
              Tooltip(
                message: MaterialLocalizations.of(context).backButtonTooltip,
                child: GlassTap(
                  label: MaterialLocalizations.of(context).backButtonTooltip,
                  onTap: () => setState(() => tab = transactionsOrigin),
                  child: GlassPanel(
                    radius: 22,
                    light: true,
                    padding: const EdgeInsets.all(9),
                    child: const Icon(Icons.arrow_back, size: 22),
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  s.transactions,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Tooltip(
                message: s.filters,
                child: GlassTap(
                  label: s.filters,
                  onTap: filters,
                  child: GlassPanel(
                    radius: 22,
                    light: true,
                    padding: const EdgeInsets.all(9),
                    child: Badge(
                      isLabelVisible: filtersActive,
                      child: const Icon(Icons.tune_rounded, size: 22),
                    ),
                  ),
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
              filled: true,
              fillColor: GlassScope.of(context).light
                  ? const Color(0x141c1822)
                  : const Color(0x33101018),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(26),
                borderSide: BorderSide(color: GlassScope.of(context).hairline),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(26),
                borderSide: BorderSide(color: GlassScope.of(context).hairline),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(26),
                borderSide: BorderSide(
                  color: GlassScope.of(context).skin.accent,
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in <(String?, String)>[
                (null, s.all),
                ('income', s.income),
                ('expense', s.expense),
                ('transfer', s.transfer),
              ])
                GlassTap(
                  label: option.$2,
                  selected: filterKind == option.$1,
                  onTap: () {
                    setState(() {
                      filterKind = option.$1;
                      limit = 30;
                    });
                    _loadTransactions();
                  },
                  child: GlassPanel(
                    light: true,
                    filled: filterKind == option.$1,
                    radius: 22,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 9,
                    ),
                    child: Text(
                      option.$2,
                      style: glassText(
                        13,
                        family: 'DM',
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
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
                        ? OutlinedButton(
                            onPressed: () {
                              setState(clearFilters);
                              _loadTransactions();
                            },
                            child: Text(s.clear),
                          )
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
                            onPressed: () {
                              limit += 30;
                              _loadTransactions();
                            },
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
      transactionsOrigin = 5;
      tab = 1;
    });
    _loadTransactions();
  }

  Widget _accountsBody() {
    final visible = visibleAccounts;
    return AccountsDashboard(
      accounts: visible,
      archived: accounts.where((a) => a['archived'] == 1).toList(),
      index: visible.isEmpty ? 0 : accountPage.clamp(0, visible.length - 1),
      controller: pages,
      money: amount,
      typeLabel: accountType,
      hidden: hidden,
      onSelected: selectAccount,
      onOpenAccount: _openAccountDetails,
      onManageAccount: manage,
      onOpenCard: _openCard,
      onOpenLinked: _openAccountDetails,
      onAddAccount: _chooseAccountType,
      onManage: () {
        final row = selectedAccount;
        if (row != null) manage(row);
      },
      onArchived: _openArchivedAccounts,
      onBack: () => setState(() => tab = 0),
    );
  }

  String _profileInitials() => profileName
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .take(2)
      .map((part) => part.characters.first)
      .join()
      .toUpperCase();

  Widget _moreBody() {
    final c = Brand.colors(context);
    final hasAccounts = accounts.isNotEmpty;
    return ListView(
      key: const PageStorageKey('more'),
      padding: EdgeInsets.fromLTRB(0, 0, 0, Brand.bottomClearance(context)),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Brand.screenX,
            10,
            Brand.screenX,
            8,
          ),
          child: AccountTopBar(
            title: s.more,
            onBack: () => setState(() => tab = 0),
            actionGlyph: 'g461dce1dc',
            actionLabel: s.settings,
            onAction: () => open(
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
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(21, 4, 21, 8),
          child: GlassPanel(
            shine: true,
            light: true,
            child: GlassTap(
              label: s.editProfile,
              onTap: () => open(ProfilePage(db: db)),
              child: Row(
                children: [
                  Container(
                    width: 51,
                    height: 51,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: GlassScope.of(context).skin.accent
                          .withValues(alpha: .35),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: .20),
                      ),
                    ),
                    child: _avatar(51),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profileName.isEmpty ? s.localProfile : profileName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: glassText(15, weight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.localProfile,
                          style: glassText(
                            12,
                            family: 'Inter',
                            color: GlassScope.of(context).skin.muted,
                            spacing: -.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const GlassGlyph('g869254026', size: 18),
                ],
              ),
            ),
          ),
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
                      Budgets(
                        db: db,
                        category: categoryName,
                        money: amount,
                        onAddExpense: _openBudgetExpense,
                      ),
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
                  Icons.storage_outlined,
                  s.dataManagement,
                  () => open(
                    DataManagementPage(
                      db: db,
                      onChanged: refresh,
                      category: categoryName,
                      hidden: hidden,
                    ),
                  ),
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
      Padding(
        padding: const EdgeInsets.fromLTRB(2, 4, 2, 8),
        child: Text(
          title,
          style: glassText(16, weight: FontWeight.w600, spacing: -.45),
        ),
      ),
      GlassPanel(
        light: true,
        radius: 23,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              rows[i],
              if (i < rows.length - 1)
                Divider(
                  height: 1,
                  indent: 49,
                  color: GlassScope.of(context).hairline,
                ),
            ],
          ],
        ),
      ),
    ],
  );

  Color _moreTint(IconData icon) => switch (icon) {
    Icons.savings_outlined => const Color(0xFFF7C47C),
    Icons.handshake_outlined => const Color(0xFF80CEC4),
    Icons.calendar_month_outlined => const Color(0xFFBCA0FF),
    Icons.category_outlined => const Color(0xFFF7C47C),
    Icons.label_outline_rounded => const Color(0xFFBCA0FF),
    Icons.analytics_outlined => const Color(0xFF8DBEFF),
    Icons.notifications_none_rounded => const Color(0xFF80CEC4),
    Icons.storage_outlined => const Color(0xFF8DBEFF),
    Icons.settings_outlined => const Color(0xFF80CEC4),
    Icons.info_outline_rounded => const Color(0xFFBCA0FF),
    _ => const Color(0xFF8DBEFF),
  };

  String? _moreGlyph(IconData icon) => switch (icon) {
    Icons.savings_outlined => 'g60349fae8',
    Icons.handshake_outlined => 'g4267efef9',
    Icons.calendar_month_outlined => 'gb8a913d5d',
    Icons.category_outlined => 'gc3af42ae9',
    Icons.label_outline_rounded => 'gf3a44eace',
    Icons.analytics_outlined => 'gb8f2d7d4e',
    Icons.notifications_none_rounded => 'g7e681e01d',
    Icons.storage_outlined => 'g09e56a951',
    Icons.settings_outlined => 'g461dce1dc',
    Icons.info_outline_rounded => 'gcd00620c7',
    _ => null,
  };

  Widget _moreRow(IconData icon, String title, VoidCallback onTap) {
    final tint = _moreTint(icon);
    return Semantics(
      button: true,
      label: title,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 53),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              children: [
                Container(
                  width: 37,
                  height: 37,
                  decoration: BoxDecoration(
                    color: tint.withValues(alpha: .09),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: GlassScope.of(context).hairline),
                  ),
                  child: Center(
                    child: _moreGlyph(icon) == null
                        ? Icon(icon, size: 20, color: tint)
                        : GlassGlyph(_moreGlyph(icon)!, size: 20, color: tint),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: glassText(14, weight: FontWeight.w500, spacing: -.2),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: GlassScope.of(context).mutedInk,
                ),
              ],
            ),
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

    final Widget body;
    if (loadFailed) {
      body = FullScreenMessage(
        icon: schemaTooNew
            ? Icons.system_update_alt_rounded
            : Icons.error_outline_rounded,
        title: schemaTooNew ? s.schemaTooNewTitle : s.loadFailedTitle,
        message: schemaTooNew ? s.schemaTooNewHelp : s.loadFailedHelp,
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
      body = OnboardingFlow(
        db: db,
        onLanguage: (code) async {
          ref.read(language.notifier).change(code);
          await db.transaction(() async {
            await db.setting('welcome_completed', 'false');
            await db.setting('language', code);
          });
        },
        onFinished: () async {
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
            visitedTabs.contains(2)
                ? ValueListenableBuilder<int>(
                    valueListenable: accountRevision,
                    builder: (_, _, _) => _accountsBody(),
                  )
                : const SizedBox.shrink(),
            visitedTabs.contains(3) ? _moreBody() : const SizedBox.shrink(),
            visitedTabs.contains(4)
                ? Reports(
                    db: db,
                    accounts: accounts,
                    money: amount,
                    category: categoryName,
                    revision: dataRevision,
                    embedded: true,
                    onBack: () => setState(() => tab = 0),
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
                    onBack: () => setState(() => tab = 0),
                    onExport: (scope) => open(
                      CsvPage(
                        db: db,
                        onChanged: refresh,
                        hidden: hidden,
                        initialScope: scope,
                        onHistory: () => setState(() => tab = 1),
                      ),
                    ),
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
          backgroundColor: Colors.transparent,
          extendBody: false,
          body: SafeArea(
            top: !welcomeNeeded,
            bottom: false,
            child: PageWidth(child: body),
          ),
          bottomNavigationBar: !ready || welcomeNeeded
              ? null
              : tab == 1
              ? SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
                    child: GlassAction(
                      text: s.addTransaction,
                      leading: const GlassGlyph('gf80df6988', size: 20),
                      onPressed: () => form(),
                    ),
                  ),
                )
              : GlassScope(
                  skin: ref.watch(glassSkin),
                  brightness: Theme.of(context).brightness,
                  opaque: opaqueNavigation || lowMemoryDevice,
                  child: GlassNav(
                    labels: [
                      s.home,
                      s.accounts,
                      s.addTransaction,
                      s.reports,
                      s.search,
                    ],
                    index: switch (tab) {
                      0 => 0,
                      2 => 1,
                      4 => 3,
                      1 || 5 => 4,
                      _ => null,
                    },
                    onTap: (v) {
                      if (v == 2) {
                        form();
                        return;
                      }
                      setState(
                        () => tab = switch (v) {
                          0 => 0,
                          1 => 2,
                          3 => 4,
                          4 => 5,
                          _ => 0,
                        },
                      );
                    },
                  ),
                ),
        ),
      ),
    );
  }
}
