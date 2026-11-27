# Paisaro — Audit Report (Phase 0)

**Audit date:** 25 November 2026
**Project:** `C:/Users/anand/OneDrive/Desktop/Paisaro/`
**Toolchain:** Flutter 3.47.7 (stable), Dart 3.13.5, Android toolchain.
**Baseline evidence:** `flutter pub get` succeeded; `flutter analyze` reported 2 info-level lints;
`flutter test` reported **19 passing tests** across 12 files; schema version **10**.

## 1. Structure reviewed

- `lib/main.dart` (1276 lines): Riverpod providers, router, onboarding, home, transaction form,
  filters, account management.
- `lib/app/`: `overview.dart` (account card, donut), `groups.dart` (categories/labels),
  `budgets.dart`, `lending.dart`, `loans.dart`, `reports.dart`, `alerts.dart`, `design.dart`.
- `lib/core/`: `database.dart` (schema + ledger operations), `money.dart`, `emi.dart`.
- `lib/l10n/`: ARB resources and generated English/Hindi localizations.
- `test/`: 12 files (ledger, migration, cards, budgets, EMI, lending, groups, alerts, overview,
  reports, restart, resume, widget).
- `android/`: manifest, Gradle Kotlin DSL, MainActivity, launch theme, icons.
- `assets/fonts/`: Manrope and Noto Sans Devanagari.
- `README.md`, `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`.

## 2. Toolchain and baseline

| Check | Result | Evidence |
|---|---|---|
| `flutter doctor`/version | Flutter 3.47.7, Dart 3.13.5 | command output |
| `flutter pub get` | Success | command output |
| `flutter analyze` | 2 info lints, 0 errors/warnings | `lib/core/database.dart:19`, `lib/main.dart:180` |
| `flutter test` | 19/19 pass | command output |
| Database | Schema v10 with explicit v1→v10 migrations | `lib/core/database.dart` |
| Release privacy | `allowBackup=false`, no `INTERNET` permission | `android/app/src/main/AndroidManifest.xml` |

## 3. Requirement audit

| Requirement | Status | Existing implementation | Missing functionality | Evidence | Priority |
|---|---|---|---|---|---|
| FIN-01 integer paise | COMPLETE | `parsePaise` exact 2dp via BigInt; `events.amount INTEGER` | — | `lib/core/money.dart`, `database.dart` | — |
| FIN-02 Indian formatting | COMPLETE | `rupees()` grouping; `MoneyText` tabular figures | — | `money.dart`, `design.dart`, tests | — |
| FIN-03 ledger architecture | COMPLETE | `events` + signed `entries`; atomic `transaction()` | — | `database.dart:721-828`, ledger tests | — |
| FIN-04 classification | COMPLETE | Opening/transfer/lend/borrow/loan/EMI kinds held outside ordinary income-expense; EMI interest posted as expense | Fees-only expenses not modelled | `database.dart`, `emi_test.dart` | Low |
| ONB-01 welcome | PARTIAL | Plain welcome text and backup warning | No dedicated branded welcome/feature walkthrough | `main.dart:1128-1141` | Medium |
| ONB-02 initial configuration | PARTIAL | First-account dialog, opening balance, type/icon/colour; language/theme in More | No single onboarding step; icon/colour not offered at first account | `main.dart:187-526` | Medium |
| ONB-03 persistence | COMPLETE | Onboarding shown only while `accounts.isEmpty` | — | `main.dart:1128` | — |
| TXN-01 types | COMPLETE | income/expense/transfer | — | `database.post` | — |
| TXN-02 fields | COMPLETE | id, kind, amount, source, destination, category, note, stamp, created implicitly, labels | No explicit created/modified timestamp columns | events table | Low |
| TXN-03 actions | COMPLETE | add, details, edit, duplicate, overflow delete + confirm | — | `main.dart:570-625` | — |
| TXN-04 validation | COMPLETE | amount>0, mandatory account/category/destination, same-ledger rejection, ≤5 labels, busy guard, rollback | — | `database.post`, tests | — |
| TXN-05 search/filters | COMPLETE | note/amount/category/account/label; today/yesterday/week/month/last month/custom; clear | — | `main.dart:825-955` | — |
| TXN-06 history | COMPLETE | date sort, icons, account, labels in form, transfer both sides, single global count, limit/load-more | Group headers by date not rendered | `history()` + list | Low |
| ACC-01 types | COMPLETE | Bank, Cash, UPI, Wallet, Debit, Credit | — | account dialog | — |
| ACC-02 management | COMPLETE | create/edit/rename/icon/colour/opening/default/archive/reactivate/include/history; guarded delete | — | `database.updateAccount`, `manage()` | — |
| ACC-03 cards | PARTIAL | Horizontal scrolling cards with icon/colour/balance/default | Not a paged swipe with indicator | `main.dart:1216-1245` | Medium |
| ACC-04 bank linking | COMPLETE | `bank_id`; shared ledger; same-ledger transfer rejection; no duplicate balance | — | `database.account/post/balanceOwner`, tests | — |
| ACC-05 total balance | COMPLETE | included, non-linked, non-credit accounts | Archived-with-funds policy documented but not surfaced in UI | `main.dart:163-170` | Low |
| CC-01 setup | COMPLETE | name, limit, opening outstanding, cycle, due | Optional icon/colour handled by account editor | account + `cards` | — |
| CC-02 dashboard | COMPLETE | limit, outstanding, available, utilisation bar, cycle/due, over-limit, history | — | `manage()` | — |
| CC-03 purchases | COMPLETE | expense on credit account increases debt, counted once | — | `post`, card test | — |
| CC-04 pay bill | COMPLETE | full/partial transfer to card, no double expense, payment history | — | `post`, card test | — |
| CC-05 reminders | PARTIAL | monthly due reminder | No separate statement/billed amount distinction | `reconcileAlerts` | Low |
| HOME-01 header | PARTIAL | Brand title, notification icon | No unread indicator; no settings shortcut | `main.dart:1104-1118` | High |
| HOME-02 total card | COMPLETE | total, hide/reveal persisted, month income/expense | — | `main.dart:1143-1178` | — |
| HOME-03 quick access | MISSING | Modules only inside More | Four home shortcuts absent | `main.dart` | High |
| HOME-04 donut | COMPLETE | real SQL category donut, total, colours, names, amounts, percentages, month shift, empty state; accessible center | Tapping a slice does not open filtered history | `app/overview.dart` | Medium |
| HOME-05 recent | COMPLETE | recent list with type icon, category, account, amount, date; View all | — | `main.dart:1179-1186` | — |
| HOME-06 FAB | COMPLETE | FAB with tooltip | — | `main.dart:1254` | — |
| HOME-07 performance | PARTIAL | SQL aggregations, 5-row recent, versioned refresh | Whole state reloaded per action; no pagination for recent | `load()` | Medium |
| BUD-01 create | COMPLETE | monthly category budget, recurrence, duplicate upsert | — | `setBudget` | — |
| BUD-02 overview | COMPLETE | limit/spent/remaining/percent/days/daily allowance | — | `BudgetMetrics` | — |
| BUD-03 status | COMPLETE | normal/near-limit/over-budget colours | — | same | — |
| BUD-04 updates | COMPLETE | SQL recomputation on load | — | `budgets()` | — |
| BUD-05 alerts | COMPLETE | 80/100 alerts deduplicated by category/period | — | `reconcileAlerts`, `alerts_test` | — |
| LEND-01 types | COMPLETE | lent/borrowed | — | `createIou` | — |
| LEND-02 fields | COMPLETE | person, principal, account, type, date, due, note, repaid/remaining, status | — | `ious`, `iou_balances` | — |
| LEND-03 behaviour | COMPLETE | principal movements excluded from ordinary income/expense | — | `lending_test` | — |
| LEND-04 dashboard | PARTIAL | list, per-person outstanding, due/overdue/settled | No aggregate "total to receive/to pay" cards | `lending.dart` | Medium |
| LEND-05 repayments | PARTIAL | partial/full repayment, account, date, history, over-payment guard | No explicit full-settle action; no repayment reversal UI | `repayIou` | Medium |
| LEND-06 settlement | PARTIAL | Settled shown when remaining is 0 | No explicit non-cash write-off | `lending.dart` | Medium |
| LEND-07 alerts | COMPLETE | due alerts | — | `reconcileAlerts` | — |
| EMI-01 setup | COMPLETE | name, lender, principal, rate, tenure, start, due day, account, notes, existing-loan switch | — | `createLoan` | — |
| EMI-02 calculator | PARTIAL | High-precision schedule exists and is tested | No standalone EMI calculator UI | `core/emi.dart` | Medium |
| EMI-03 dashboard | PARTIAL | principal, interest, installments paid, remaining, next due | No total repayment or progress bar | `loans.dart` | Medium |
| EMI-04 payment | COMPLETE | account deduction, principal/interest split, schedule update, duplicate guard | — | `payInstallment`, `emi_test` | — |
| EMI-05 schedule | COMPLETE | number/due/EMI/principal/interest/remaining(status by icon) | Remaining principal column not shown | `loans.dart` | Low |
| EMI-06 reminders | COMPLETE | local EMI alerts | — | `reconcileAlerts` | — |
| CAT-01/02 defaults | COMPLETE | 13 expense + 7 income categories | — | `database.onCreate` | — |
| CAT-03 custom | COMPLETE | create/edit/icon/colour/archive, duplicate-name guard | Reassignment flow on archive absent (archive retains history) | `saveGroup`, `groups.dart` | Low |
| LABEL-01 management | COMPLETE | create/rename/recolour | Delete absent (safer default) | `saveGroup` | Low |
| LABEL-02 transaction labels | COMPLETE | selection, ≤5 trigger guard, filtering | — | `post`, `event_labels` | — |
| LABEL-03 dashboard | COMPLETE | income/expense/net/count/history, day/week/month, no double count | — | `LabelReport` | — |
| REP-01 reports | PARTIAL | SQL income/expense by day/week/month/category/account + custom range | No charts; only month range preset | `reports.dart` | Medium |
| NOT-01 notifications | PARTIAL | local scheduling, in-app centre, per-module toggles, read/unread, backup frequency, permission handling | No mark-all-read, no module shortcuts, no unread badge | `alerts.dart` | High |
| BKP-01 backup | MISSING | Only reminder preference | No export file at all | — | Critical |
| BKP-02 encryption | MISSING | — | No AES-GCM/PBKDF2 backup | — | Critical |
| BKP-03 restore | MISSING | — | No restore, preview, safety backup or atomic replacement | — | Critical |
| BKP-04 reminders | PARTIAL | Weekly/monthly reminder setting and alerts | No last-backup date, no backup action to accompany it | `alerts.dart` | High |
| CSV-01 export | MISSING | — | No CSV export | — | Critical |
| CSV-02 import | MISSING | — | No CSV import/mapping/preview | — | Critical |
| HLTH-01 data health | MISSING | — | No health screen or checks | — | High |
| SEC-01 app lock | MISSING | Dependencies present (`local_auth`, `flutter_secure_storage`) but unused | No PIN/biometric/inactivity lock | `pubspec.yaml` | High |
| SEC-02 offline privacy | PARTIAL | Private storage, `allowBackup=false`, no INTERNET | Lock/erase not implemented; no privacy policy page | manifest | High |
| SEC-03 erase all | MISSING | — | No erase workflow | — | High |
| SET-01 settings | PARTIAL | Language/theme/visibility/default/notifications/categories/labels | No settings hub, backup/CSV/health/lock/erase/privacy/terms/about/version | `main.dart` More tab | High |
| THM-01 themes | COMPLETE | Light/dark/system, immediate, persisted | Some new surfaces need verification | `Brand.theme` | — |
| LNG-01 localization | PARTIAL | EN/HI ARB + generated files; most existing strings localized | All new features need EN+HI keys | `lib/l10n` | High |
| UX-01 UI/UX | PARTIAL | Brand palette, Material 3, cards, 16dp padding, 56dp buttons | No onboarding polish, no quick access, no settings hub, limited charts | `design.dart` | High |
| ANM-01 animation | PARTIAL | Native transitions, progress indicators | No purposeful money/chart/card motion or reduced-motion handling | — | Medium |
| DB-01 database | COMPLETE | v10 explicit upgrades, FKs, checks, unique/default index, non-destructive | Backup/health rely on same schema | `database.dart`, migration tests | — |
| PERF-01 performance | PARTIAL | SQL aggregates, indexes, limit/lazy loading | No profiled 1k/10k/50k fixtures; full refresh per action | — | Medium |
| TEST-01 testing | PARTIAL | 19 tests incl. money, transfers, rollback, cards, budgets, EMI, lending, groups, alerts, migration, restart, widget | No backup/CSV/health/lock/erase tests; no large-dataset profile | `test/` | High |
| DEV-01 device | BLOCKED | — | No physical Android device/emulator attestation possible here | environment | Blocked |
| REL-01 release | PARTIAL | Arm64 release APK previously built; manifest verified | Production signing credentials unavailable; AAB not verified this run | Gradle debug signing | Blocked |

## 4. Database risks

1. **No backup path exists** — the single largest data-loss risk for an offline app. Critical.
2. Deleting an `events` row referenced by `iou_payments` is rejected by the FK (no cascade). A
   repayment reversal needs an explicit two-step delete; implement it in one transaction.
3. `history()` interpolates epoch integers from `DateTime.now()` into SQL for the monthly summary;
   values are internal and safe, but parameterization should be added while touching the file.
4. Category archiving retains references (correct), but there is no reassignment helper for users
   who want to retire a category entirely.
5. `reconcileAlerts` runs on every load when any notification key exists; acceptable, but should be
   debounced with backup/CSV work.

## 5. UI/UX problems

- No settings hub; settings are a flat list at the bottom of "More", mixed with module links.
- No unread indicator on the bell; notification centre has no bulk action or module shortcuts.
- Account "cards" are a scroll row, not a paged carousel with an indicator.
- Home has no four-shortcut quick access row.
- Spending donut is not tappable and has no legend drill-down.
- EMI calculator and loan progress visuals are missing.
- Reports have no charts.
- Several empty states are plain text; no illustration/brand treatment.
- Backup/CSV/health/security are entirely absent from navigation.

## 6. Security concerns

- App lock and erase are absent, while the app holds sensitive financial data.
- `allowBackup=false` and no `INTERNET` permission are correctly set.
- Release signing uses the Flutter debug keystore: acceptable only as a test artifact.
- Any app lock must state clearly that it does not encrypt the SQLite file.
- Backup encryption must use maintained primitives (AES-256-GCM + PBKDF2), never custom crypto.

## 7. Performance concerns

- `Book.load()` re-queries every list on each action; with 50k rows the filtered history is indexed,
  but the account/summary queries should stay aggregate-only (they mostly are).
- `spending()` and `report()` use SQL aggregation; good.
- Charts rebuild with the page; acceptable at current sizes.
- Backup/CSV encryption and parsing must run off the UI isolate or at least yield between rows.

## 8. Recommended sequence

1. Backup + encrypted restore (data safety first).
2. CSV export/import.
3. Data health.
4. Settings hub, app lock, erase.
5. Home header + quick access + paged accounts + donut drill-down.
6. EMI calculator, lending settlement, loan progress, report chart.
7. Notification centre polish.
8. Localization, animation, accessibility, tests, release verification.

## 9. Conclusion

The ledger foundation, core transaction/account flows, cards, budgets, EMI, lending and labels are
implemented and tested. The product is **not complete**: backup/restore, CSV, data health, app lock,
erase, settings hub and several dashboard/notification/report surfaces are missing or partial.
Implementation proceeds automatically per `IMPLEMENTATION_PLAN.md`.
