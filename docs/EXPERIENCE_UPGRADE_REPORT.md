# Paisaro experience upgrade — 2026-11-27

## Implemented in the existing Flutter application

No framework replacement, schema migration, cloud dependency, login requirement
or financial-record rewrite. Schema remains **11**. Integer-paise posting,
atomic transfers, backup/restore, Budgets, Lending/IOUs, EMI/Loans and Reports
remain in place. Existing forest/lime typography, light/dark themes, native
navigation and low-performance opaque fallback were reused.

### Reference review
- Reviewed sampled frames of supplied `5799.mp4`: swipe/snap account selection,
  partial next-card preview, pagination and account-specific history.
- Reviewed the supplied welcome illustration and transaction Search screenshot.
  Adapted their composition and interaction, not the other application's colors
  or branding. Welcome artwork is native vector drawing with no fake amounts.
- `5800.mp4` was not available in the uploaded directory. Current source and
  previous release captures supplied the incumbent-app evidence; no claim to
  having inspected that missing recording.

## Feature changes

| Area | Functional implementation |
|---|---|
| Welcome | Monochrome/forest cards, rupee wallet, spending ring and receipt, shadows and gradient fades. Finite entrance/float, heading and CTA motion; no perpetual animation or runtime assets. Edge-to-edge illustration with readable system bars; scrolling at large text. Get Started persists `welcome_completed` then opens the existing first-account/restore setup. Existing accounts or prior preferences bypass welcome. |
| Accounts | Native PageView covers bank, linked debit/UPI, credit, cash, wallet and other existing account types. Snapping, adjacent preview, inactive scale/opacity, haptic selection and tappable 48dp animated pagination. Management/archive actions retained. |
| Account cards | Name, type, existing icon, real balance/outstanding, optional holder/last four, favorite, real daily balance graph and monthly income/expense. Missing optional fields hidden. Linked cards explicitly identify their shared bank balance. Larger money wraps rather than shrinking. Constrained cards can scroll internally at extreme text sizes. |
| Balance history | Derived from signed ledger entries: pre-period opening balance plus daily deltas. Includes opening entries and both transfer legs in the appropriate account, not fake/random points. Tap or long-press scrub shows the recorded daily balance/date; accessible increase/decrease actions are provided. Amount hiding removes graph values as well as balances. |
| Selected history | Switching accounts reloads only the selected scope, not the global screen. Request-generation and selected-ID checks protect rapid A→B→A switching and older results. Inline loading/error/Retry hides stale history and amounts; a shared 180ms fade introduces the new history without a timer per row. Redundant history headings consolidated. |
| Search | Rounded input with clear/filter controls; responsive Income/Expense/Net Balance surface and retained income/expense trends. Full matching count; newest, oldest, highest, lowest and name sorting. Bounded preview with Load more and full history navigation. Search covers notes/names, accounts, categories, labels and exact amounts. |
| Filters | Existing type/account/category/label/calendar filters plus exact-paise minimum and maximum amounts, validation, Reset Filters and Apply Filters. Amount limits carry into full Transactions; Search's sort carries into View all. |
| Export | Search exports its entire matching scope and chosen order, not just the visible preview. Reuses the existing BOM CSV format, formula-safe text escaping and exact amount formatting; preserves label delimiters. Uses the Android file picker with cancellation and error handling. |
| Labels | Existing multiple assignment, history, edit and safe deletion retained. Create a label directly within the transaction form—even when none exist—and select it immediately. Color and icon choices persist. The parent label cache is notified without reloading the financial ledger, so the label remains available even when the transaction draft is cancelled. Icon metadata uses existing settings, is included in backups and is removed on deletion, without changing the financial schema. |
| Rows/Home/navigation | Shared rows now use green income, red expense and neutral transfers, date/time, custom labels and source→destination. Isolated row semantics avoid duplicate announcements. Recent section headings wrap instead of truncating. Home still leads with Total Balance and preserves all shortcuts, summaries and visibility controls. Tabs and the navigation underline gain restrained motion without destroying mounted caches. |

## Financial audit and boundaries

- Home and Accounts read the **same `total`**, from the same loaded account
  snapshot. Eligibility: active + included + independent + not Credit.
  A linked debit/UPI instrument shares its bank's signed entries and is excluded
  from the asset total. Credit limits never enter available assets.
- The old card set omitted cash/wallet/linked instruments and could visually
  separate the selected account from the carousel. The new carousel uses the
  same visible-account selection as the history and manages stale requests.
- Search Net Balance is strictly filtered ordinary income minus ordinary
  expense. Transfers and lending/EMI principal are not reclassified as income or
  expense. Existing interest expense handling is retained, not counted again as
  principal. Label totals are not summed across overlapping labels.
- Charts are **daily closing balances for the current month through today**,
  not interpolated intraday events or bank feeds. They follow the parent ledger
  for linked instruments, explicitly labeled as shared. Existing future-dated
  entries remain untouched: period charts and the complete ledger balance can
  legitimately differ when records are dated outside the chart interval.
- No transaction-level excluded-status flag exists in the current model.
  Account inclusion controls the available-asset total; it is not silently
  repurposed as transaction exclusion. No unsupported exclusion filter or fake
  badges were added.
- No recording-based mismatch was “fixed” by editing balances. The unavailable
  `5800.mp4` prevents reproducing its particular discrepancy. Current consistency
  is enforced by the shared total and regression checks.

## Verification

- `flutter analyze --no-pub`: clean.
- Full suite: **205/205 passing**. Covers the original financial, migration,
  backup, transfer, edit/delete, budget, lending, EMI, labels and UI tests plus
  eleven new upgrade cases.
- New checks exercise first-run completion/re-entry, upgrade bypass with exact
  ledger-entry equality, Search sorting/count/net/range validation through UI,
  all five backend orders, full-result aggregates, one-paise precision,
  parent/linked balance series, filtered CSV, label icon persistence/deletion,
  in-composer label creation, accessible row tap actions, cross-date amount
  ordering after View all, reduced-motion pagination, and English/Hindi
  320dp/2×/reduced-motion welcome.
- Existing responsive matrices cover 320/360/390/412/480, English/Hindi,
  light/dark, large text, keyboards, credit limits and long financial values.
- Native Android profile integration passes six carousel swipes **and six
  pagination taps**, checking account selection/history in both motion modes.
- **Normal animations explicitly enabled:** `disable_animations=false`,
  **808 frames**, p90 build **1.443ms**, p90 raster **14.289ms**;
  2 build and 22 raster frames exceeded 16.67ms.
- **Reduced motion:** `disable_animations=true`, **709 frames**, p90 build
  **1.200ms**, p90 raster **6.214ms**; 0 build and 14 raster frames exceeded
  16.67ms. Normal and reduced results are distinct scenarios, not an old/new
  speedup. Earlier 699/698-frame candidate samples did not record motion mode
  and must not be presented as normal-animation certification.
- API37 x86_64 emulator, after-only samples; not sustained-60-FPS or physical-
  phone certification. Manual opaque preference was false and automatic blur
  fallback was observed. Original Android animation scales (0) were restored
  after the normal-motion experiment. Raw logs and mode flags are retained.
- SQL regression fixture: startup **14 SELECTs** (two new selected-chart reads),
  **0** reads for twelve warmed tab switches and **1** for a simple full-history
  query. Only the selected account's chart is fetched, not every card per build.
- Android release APK builds; signatures, offline manifest and architecture
  checks are recorded under `verification/experience-upgrade/`.

Native emulator captures are under `screenshots/after/experience-upgrade/`.
Captures `01`–`06` are early checkpoints; `07`–`12` cover the welcome, account
cards and label flow after layout polish. `13`–`20` capture the subsequent
accessible Search controls, amount filters, ₹75 chart readout, separate ₹500
credit outstanding, matching Home total, and dark mode at 1.3× text. The emulator
theme and font scale were restored to their original values after capture.
Captures `21`–`24` show later delivery checkpoints. Capture `25` is a fresh
pagination-only probe (zero-opening bank, ₹100 cash), confirming a real tap
selects cash with Android animations disabled; it is a separate fixture from
the ₹5,075 accounting example below.
Disposable UI fixtures use a bank ₹5,000 and cash ₹100; recording a ₹25 cash
expense gives cash ₹75 and total assets ₹5,075, with the same expense and Hostel
label in account history and Search. These are test fixtures, not production
seed data. Only `emulator-5554` is used for native verification; the connected
physical phone is not updated or cleared by this task.

The credit fixture has a ₹10,000 limit and ₹500 outstanding (₹9,500 available
credit), neither inflating the ₹5,075 asset total. Reinstalling the APK with `-r`
and cold launching retained these fixtures and bypassed welcome. A selected
chart point was checked against the displayed ₹75 closing cash balance.

One final regression check caught that date headers could regroup an amount-
sorted full-history list. Amount/name orders now render flat in backend order;
date orders retain date groups. No financial records were changed to fix this.

Native testing also exposed zero-duration pagination animations with Android
Remove animations enabled. Pagination now uses the centralized selection path
and **jumps immediately** in reduced motion rather than passing a zero duration
to an animated scroll. A dedicated regression and both native motion modes pass.

## Files changed

- `lib/main.dart`
- `lib/app/design.dart`, `navigation.dart`, `search_discovery.dart`, `flows.dart`,
  `labels.dart`, `transaction_row.dart`
- New: `lib/app/welcome.dart`, `balance_chart.dart`, `selection_fade.dart`,
  shared `label_editor.dart` (keeps editor reuse free of page/composer cycles)
- `lib/core/database.dart`, `csv_io.dart`; new `finance_insights.dart`
- English/Hindi ARBs and generated Flutter localization output
- New `test/experience_upgrade_test.dart`; updated account-history, refinement
  UI, screen-flow and localization-resource regression tests
- `integration_test/refinement_frames_test.dart` (opt-in carousel scenario),
  new `test_driver/experience_driver.dart`
- `DESIGN.md`, `README.md`, this report, verification logs and native captures

## Remaining limitations / release gates

- Deliverables: `dist/paisaro-experience-upgrade.apk` and
  `dist/paisaro-experience-upgrade.aab`. Final byte sizes/SHA-256 are in
  `docs/verification/experience-upgrade/artifacts.json`; signature checks and
  arm64-v8a/armeabi-v7a/x86_64 AOT inventories are alongside it.
- Debug-signed **test release**, not an owner-signed Play production artifact.
- Builds and native verification are Android-only; no iOS build was run on Windows.
- Physical/OEM performance, complete TalkBack walkthrough, exhaustive rendered
  contrast and large-text hardware coverage remain open. Existing 3:1 field-edge
  contrast regression tests remain in place.
- Previous-period dotted chart comparison and decorative parallax are optional
  and not added. Charts use daily closing points, not every intraday event.
- Existing native save-file/notification/biometric/recovery gates are not all
  re-certified by widget tests. CSV encoding/scope are tested; real Android
  export destination selection still needs hardware confirmation.
- A truly untouched legacy empty database with no accounts, preferences or
  onboarding marker is indistinguishable from a new database; it receives the
  welcome. Existing populated/configured users bypass it without record changes.
- No new exclusion model, bank logos without supplied assets, app-lock encryption
  claim, fake transactions, dependency or network permission was introduced.
- No commit or push, and no physical-phone installation was performed.
