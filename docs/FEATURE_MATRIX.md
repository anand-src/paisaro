# V4 feature matrix

Updated during V4 implementation; final verification is recorded in `TEST_REPORT.md`. V3 snapshot: `archive/v3/FEATURE_MATRIX.md`. Status words distinguish implementation from native verification.

| V4 requirement | Status | Evidence / remaining gate |
|---|---|---|
| Existing offline SQLite v10 and integer paise | Complete | Atomic ledger retained; no migration/data reset; core regression suite |
| Eligible totals and linked balances | Complete | Parent ledgers aggregated once; credit limits excluded |
| Ordinary account income/expense classification | Complete in code | Transfer/principal excluded from ordinary totals; linked-account UI regression updated |
| Linked transfer presentation | Complete in code | Destination bank owner resolved for signed history; incoming linked-transfer regression added |
| Floating glass navigation | Partial | Implemented, native glass/opaque inspected; compact label correction passed fresh review; frame performance remains unverified |
| Add Transaction reference layout | Complete for tested scope | 40sp amount/hint, chips/all picker, contextual Save and exact validation; native income/expense/transfer and real keyboard checked; broader OS/device matrix open |
| Details overflow | Complete for tested scope | Native details/menu captured; automated create/confirmed-delete/cancel and long-content/2x tests pass; exhaustive native edit/copy/delete matrix open |
| Account carousel | Complete for tested scope | Native swipe selects Pocket, balance/history update correctly; adaptive cards and capped indicators; wider populated/OEM matrix open |
| Home | Complete for tested scope | Real balance/chart, five width captures and Hindi/dark/large text; chart legend correction passed fresh review |
| Categories/labels | Partial | Contextual outline glyphs, custom icon/color propagation, management/analytics retained; native edit review pending |
| Budgets | Partial | Native creation plus automated exact paise, daily allowance and 80/100 thresholds; delivery/device matrix open |
| Lending/repayments | Partial | Native creation, partial repayment and settle-in-full checked; core reversal tests pass; complete native reversal/due-date matrix open |
| Loans/EMI | Partial | Calculator, principal/interest schedule/payment retained; stacked metrics; native nested actions not exhaustively verified |
| Reports | Partial | SQL totals/text alternatives and populated layout tests pass; final destination captured; exhaustive native filters/open states unverified |
| Reminders | Unverified natively | Preference/history sections refreshed; core alerts tested; delivery/reboot matrix not yet proven |
| Backup/restore and CSV | Unverified natively | Core integrity/atomic/mapping tests; refreshed actions and hierarchy; OS file flows need explicit verification |
| PIN/biometrics/inactivity | Unverified natively | Crypto tests, secure storage, lock UI retained; no claim of database encryption |
| Theme/language/visibility persistence | Complete for tested scope | Full responsive/workflow suite passes; native Hindi/cold relaunch, dark/large and opaque toggles checked |
| TalkBack and every touch target | Unverified | Navigation semantics and Android target guideline tests; manual whole-app audit remains distinct |
| Token/status/glass contrast | Complete for tested pairs | 36 pairs >=4.5:1 (minimum4.6156); not a whole-app rendered contrast audit |
| Official branding | Complete in code | Existing supplied-logo launcher/adaptive/monochrome/splash/store assets; logo uses contain; no competitor asset bundled |
| Browser React prototype | Missing (optional, not selected) | Browser research performed; native app/database not changed to support web |
| APK/AAB/privacy inspection | Complete for test builds | Final packages built, AOT libraries/hashes verified; no INTERNET; debug signature. AAB verification warnings documented; not production signing |
| Production signing / physical-device matrix | Blocked | Owner keystore absent; emulator is the currently available device |

## Historical V3 implementation summary

| Feature | Implementation | Evidence / remaining work |
|---|---|---|
| Offline SQLite, paise/INR | Preserved, schema v10 | Core regression tests |
| English/Hindi, light/dark | Preserved and expanded | Resource parity + 60 primary layout cases; native Hindi/dark inspection |
| Onboarding/first account | Redesigned | Form workflow test |
| Home and balance privacy | Redesigned | Workflow + layout tests |
| Transactions search/filter/pagination | Redesigned | Ledger history tests; widget layout |
| Add/edit/duplicate/delete | Sheets | Create/delete/cancel UI regression; edit/duplicate core tests |
| Accounts and linked bank instruments | Carousel + scoped history | Ledger/linked UI tests; native swipe and empty-account history confirmed |
| Credit utilization/payment records | Retained, new account presentation | Credit-card ledger tests |
| Budgets | Redesigned summary/status/progress | Budget core + secondary layout tests |
| Lending and repayments | Preserved, refreshed surfaces/empty state | Lending + reversal tests; secondary empty layout |
| Loans/EMI/calculator | Preserved, refreshed surfaces/empty state | EMI tests; secondary empty layout |
| Categories/labels | Preserved, theme + empty-state updates | Group tests; populated category layout |
| Reports | Preserved, adaptive semantic colors | Secondary populated report layout |
| Reminders | Local-only implementation retained | Alert core tests; native delivery not fully verified |
| Backup/restore, CSV, data health | Retained, shared theme | Core tests + secondary layouts; native file flows pending |
| PIN/biometrics | Retained | Crypto tests; physical biometric verification pending |
| Branding/splash/store icon | Supplied logo assets | Emulator launcher/splash confirmed; themed/OEM masks not exhaustively tested |
| Production release | APK/AAB built and verified | Debug-signed test builds; owner keystore and wider native QA still required |
