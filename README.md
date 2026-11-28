# Paisaro

**Your Money. Your Control.**

## Current local release audit — 2026-11-27

Candidate **1.0.1+2**, schema **11**: analysis clean and **278/278 tests pass**.
Unlock callback/challenge safety, verified backup export, future-EMI editing,
large-text loan history and legacy-currency protection were hardened locally.
APK/AAB compile and pass archive/alignment checks, but are **debug-signed diagnostic
builds**, not Play-upload candidates. Closed-testing verdict: **BLOCKED** pending
authorized upload signing and native acceptance checks (the QA emulator crashes
before app installation). No audit changes were pushed or uploaded.

See [`docs/RELEASE_CLOSED_TESTING_REPORT.md`](docs/RELEASE_CLOSED_TESTING_REPORT.md)
for commands, evidence boundaries, artifacts and outstanding release gates.

## Historical: experience upgrade — 2026-11-27

Persistent first-run welcome, animated all-account carousel, real daily balance
charts, scoped history, filtered Search net/count/sorting/amount ranges/CSV and
in-composer label creation with icon choices. Existing ledger and schema 11
preserved. **205/205 tests pass**, analysis clean; release APK/AAB built and
signatures verified, with no INTERNET permission in the APK.

APK: `dist/paisaro-experience-upgrade.apk` (debug-signed test build, not installed
on the physical phone). Full changes, file list, native measurements and gates:
[`docs/EXPERIENCE_UPGRADE_REPORT.md`](docs/EXPERIENCE_UPGRADE_REPORT.md).

The sections below record earlier delivery checkpoints, not current test counts.

## UI refinement and performance pass

Removed Accounts type tabs, compacted banking cards and balance presentation,
unified shell transaction rows and outline icons, and refined navigation with
automatic low-RAM/slow-raster opaque fallback. Navigation no longer overlays
content. **189/189 tests pass**, analysis clean. Measured warm-tab SQL reads:
12→0; history-search reads: 15→1. Native profiling succeeded, but sustained
60 FPS remains unverified. APK: `dist/paisaro-refinement-release.apk`
(debug-signed test build; not installed on the physical phone).
Full report: [`docs/UI_REFINEMENT_REPORT.md`](docs/UI_REFINEMENT_REPORT.md).

## Search and Transactions update

Search now provides a period-filtered cash-flow overview with real sparklines,
live transaction discovery and View all. Full Transactions shares the compact
rows and retains existing filtering/details workflows. **186/186 tests pass**;
analysis clean; APK/AAB built and verified. APK:
`dist/paisaro-search-update-release.apk` (debug-signed test build).
Evidence: [`docs/SEARCH_TRANSACTIONS_UPDATE.md`](docs/SEARCH_TRANSACTIONS_UPDATE.md).
Tested on the emulator; not yet installed on the physical phone.

## Labels update

Reference-led Labels list/grid and details now include scoped real totals,
income/expense counts, grouped history, pre-tagged transaction creation,
editing and safe confirmed label deletion. **162/162 tests pass**, analysis clean;
APK/AAB built. APK: `dist/paisaro-labels-update-release.apk` (debug-signed test
build). Full evidence: [`docs/LABELS_UPDATE.md`](docs/LABELS_UPDATE.md).
This update is tested on the emulator, not yet installed on the physical phone.

## Accounts/Home update

The latest update combines Home balance/income/expense, adds a daily transaction feed, active-account totals,
Savings accounts, holder/last-four metadata, primary/accent colors, and
Home/Accounts/Reports/Search glass navigation. Advanced modules remain in More
from Home. The additive database migration is **v10 → v11**; retain backups and
do not downgrade an upgraded database. Currency remains INR-only.

Artifacts: `dist/paisaro-accounts-update-release.apk` and
`dist/paisaro-accounts-update-release.aab`. Verification and limitations:
[`docs/ACCOUNTS_HOME_TEST_REPORT.md`](docs/ACCOUNTS_HOME_TEST_REPORT.md).
These are debug-signed test builds, not production-signed releases.
Final update verification: **138/138 tests pass**, analysis clean, APK/AAB built,
signatures verified, no APK INTERNET permission, final APK installed/launched on
the emulator. Physical-phone verification remains outstanding for this update.

## Historical V4 redesign status

The existing app is upgraded in place: bounded glass navigation with an opaque
fallback, amount-first chip transaction entry, details overflow actions,
account-specific history and responsive light/dark layouts. Schema remains v10.
Financial regression and final Android package verification are tracked separately
from implementation; an implemented control is not automatically native-certified.

Current V4 evidence and remaining release gates are tracked in
[`docs/TEST_REPORT.md`](docs/TEST_REPORT.md); see also
[`docs/PRD_V3.md`](docs/PRD_V3.md), [`docs/BUG_TRACKER.md`](docs/BUG_TRACKER.md)
and [`docs/QA_TEST_PLAN.md`](docs/QA_TEST_PLAN.md).
Previously recorded V2/V3 artifact hashes and device smoke results below must not
be treated as proof for the redesigned build. Production signing remains blocked
until release credentials are provided.

V4 test builds: `dist/paisaro-v4-1.0.0-release.apk` and
`dist/paisaro-v4-1.0.0-release.aab`. Final automated suite133/133 passes;
analysis clean. Packaged APK has no INTERNET permission. Both artifacts use the
Android Debug certificate and are **not production-ready**. Final hashes and
remaining native verification gates are in `docs/TEST_REPORT.md`.
Built design tokens/components: `DESIGN.md`; before/after evidence:
`docs/screenshots/before/v4/` and `docs/screenshots/after/v4/`.

Paisaro is a premium, fully offline personal finance manager for Android, built
with Flutter, Drift and SQLite. It has no login, no cloud sync, no ads, no
analytics and **no `INTERNET` permission**. Every record stays in the app's
private database on the device.

Amounts are stored as integer paise, validated exactly, and displayed in Indian
rupee grouping. English and Hindi are both complete, including every new screen.

## What is implemented

### Dashboard and navigation

- One-screen local profile setup: required name and optional photo; explore Home
  without creating an account. Language and appearance remain in Settings.
- Home header with settings shortcut and a notification bell showing an unread
  badge.
- Four quick actions: budgets, lending, EMI calculator and labels.
- One combined balance/current-month income/expense card, followed by shortcuts
  and a paginated daily transaction feed with Today, Yesterday and older history.
- Account cards in a paged carousel with page indicators.
- Floating Home/Accounts/Reports/Search navigation and central Add, clipped
  20-sigma blur, opaque preference, reduced-motion/high-contrast fallback.
- More module menu reached from Home; Settings is a dedicated hub.

### Money and records

- Accounts: bank, savings, cash, wallet, UPI/debit/credit instruments, linked bank
  ledgers, opening balance, default account, archive/reactivate, include/exclude
  from totals.
- Events + entries ledger: expense, income, transfer and opening balance. Edits
  replace the event and entries atomically; failed edits roll back.
- History with combined text, account, category, amount, type and calendar
  filters, including either side of a transfer.
- Custom categories and labels, budgets with thresholds, credit cards with
  statements/utilization, lending/IOUs, and loans with EMI schedules.
- Transaction composer with INR amount, account/category chips, destination
  selection, date/time, up to five labels, multiline note and contextual Save.
- Structured transaction details with Edit/Duplicate/Delete overflow and
  confirmed deletion; account summaries exclude transfers from ordinary cash flow.
- Lending: totals to receive/pay, settle-in-full prefill, repayment reversal.
- Loans: EMI calculator, total repayment, progress and next due.
- Reports: monthly income/expense bar chart with an accessible text alternative.
- Notification centre: generated locally, mark-all-read, module shortcuts.

### Backup, CSV and health

- **Backup:** snapshots every table plus schema/format/version/timestamp.
  Optional password protection uses PBKDF2-HMAC-SHA256 (210,000 iterations) and
  AES-256-GCM with random salt and nonce (`PAISARO1` envelope).
- **Restore:** validates the envelope, previews counts and net ledger, offers a
  safety copy, and replaces data atomically with deferred foreign keys. Invalid
  or wrong-password files never modify existing data.
- **CSV export:** UTF-8 with BOM, CRLF, canonical headers, date/account filters,
  correct quoting and formula-injection neutralisation.
- **CSV import:** column detection/mapping, strict date and amount validation,
  duplicate detection, preview/counts, per-row errors, atomic apply, and
  rejection of transfers inside one linked ledger.
- **Data health:** read-only checks for invalid amounts, unknown kinds, missing
  entries, broken transfers, category mismatches, duplicates, lending/loan
  inconsistencies, unsafe bank links, orphan entries and broken references.
  Nothing is ever changed or deleted from this screen.

### Security and settings

- Settings hub for appearance/language, default account, security/data, legal
  and about.
- App lock with a 4–6 digit PIN hashed with salted PBKDF2 in secure storage,
  optional biometric unlock through `local_auth`, and an inactivity timeout.
  The UI clearly states that app lock does **not** encrypt the database.
- Lock storage/credential failures fail closed and offer Retry; the app does not
  silently disable a configured lock. App lock is not database encryption.
- Erase all data with a typed confirmation, notification cancellation, and
  reseeding of default categories.
- Offline privacy policy, terms, about, version and licenses.

## Database

Schema version **11**; this release audit adds no schema migration.

| Version | Adds |
|---|---|
| 1 | accounts, categories, events, entries, settings |
| 2 | account archived/included/preferred flags |
| 3 | bank links for UPI/debit instruments |
| 4 | appearance preference |
| 5 | custom grouping (categories/labels) |
| 6 | credit cards |
| 7 | budgets |
| 8 | lending/IOUs and repayments |
| 9 | loans and installments |
| 10 | local alerts |
| 11 | account identity, currency and accent metadata |

A fresh database seeds 20 default categories (13 expense, 7 income) and a fresh
start after “Erase all data” reseeds them too. Balances always derive from
signed ledger entries; transfers post to both sides in one transaction.

## Project layout

- `lib/main.dart` — app shell, dashboard, onboarding, More menu, navigation.
- `lib/app/` — screens and UI (accounts, history, budgets, cards, lending,
  loans, reports, alerts, settings, data tools, lock, design system).
- `lib/core/` — database/ledger, money parsing, EMI, backup, CSV, health and
  lock cryptography.
- `lib/l10n/` — local English/Hindi ARB resources and generated bindings.
- `test/` — financial, persistence, UI workflow, responsive and contrast regressions.
- `integration_test/` / `test_driver/` — disposable native performance harness;
  profiling has not yet produced valid frame timings; see `docs/NATIVE_PERFORMANCE_V4.md`.

## Build requirements

- Flutter 3.47.7 / Dart 3.13.5 (stable) or compatible.
- Android SDK Platform **37** (required by `flutter_local_notifications` 23) and
  build-tools; `compileSdk = 37`, `minSdk = 24`, `targetSdk = 36`.
- Android `cmdline-tools` for release **AAB** builds, because Flutter verifies
  native debug symbols with `apkanalyzer`.
- Release signing is not configured. `android/app/build.gradle.kts` still uses
  the template debug signing config.

```bash
flutter pub get
dart format .
flutter analyze
flutter test
flutter build apk --release
flutter build appbundle --release
```

If this checkout sits in a OneDrive-synced folder, Gradle may fail with
`not a regular file` on build outputs. Build from a local folder or temporarily
redirect `build/` to local disk.

Always confirm a release APK contains `lib/<abi>/libapp.so`; an APK without it
is a stale/incomplete build and will crash at launch with `VM snapshot invalid`.
Run `flutter clean` and rebuild if the APK looks unusually small.

## Historical V2 verification (25 November 2026; not V4 evidence)

- `dart format .` — pass, 41 files formatted.
- `flutter analyze` — **No issues found**.
- `flutter test` — **37 / 37 pass**, 17 files.
- Release APK and AAB both build; the APK contains the AOT `libapp.so` for all
  ABIs, and the AAB passes Flutter's debug-symbol check.
- APK installed and launched on a CPH2531 running Android 15: process stayed
  alive, Transactions screen rendered, and logcat showed no fatal errors.
- Packaged manifest: package `app.paisaro.paisaro`, version `1.0.0+1`,
  `allowBackup="false"`, no `INTERNET` permission. Permissions are limited to
  biometrics, notifications, boot rescheduling, vibration and the app-internal
  dynamic-receiver permission.
- Signed with the Android **debug** certificate only.

Artifacts are in `dist/`. See `TEST_REPORT.md` for hashes, manifest evidence and
the full test inventory.

## Known limitations

- **No production signing:** artifacts are debug-signed test builds. A real
  keystore/Play configuration is required before distribution.
- **Limited device testing:** launch and basic rendering were verified on one
  CPH2531 (Android 15). Biometric prompts, SAF pickers, notification delivery,
  lifecycle auto-lock, TalkBack, large-text layouts, dark/light visual QA and
  airplane-mode acceptance were not exercised on hardware.
- App lock controls access to the UI; it does not encrypt the SQLite database.
  Encrypted backups are separate and password-based.
- Email/SMS/cloud import is intentionally out of scope.
