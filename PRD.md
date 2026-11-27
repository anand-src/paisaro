# Paisaro — Master Product Requirements (implementation reference)

Version 2.0 · Flutter/Dart · Android-first · Drift + SQLite · INR · English + Hindi · fully offline.

## Product rules

No login, cloud, Firebase, Supabase, external finance API, ads, analytics, internet permission,
bank sync, runtime font download, fake statistics, placeholder buttons, destructive migrations or
automatic deletion of financial records. Every core feature must work in airplane mode. Existing
user data must survive updates.

## Requirement index

| ID | Requirement | Acceptance summary |
|---|---|---|
| FIN-01 | Integer paise | All money stored as `int` paise; exact 2dp parsing; no floating point money |
| FIN-02 | Indian formatting | `₹1,23,456.78`, tabular figures, consistent everywhere |
| FIN-03 | Ledger | Events + signed entries are the only balance source; atomic writes |
| FIN-04 | Classification | Opening/transfer/lending principal/loan principal excluded from income-expense; only EMI interest and fees count as expense |
| ONB-01 | Welcome | Purpose, offline, privacy, backup warning |
| ONB-02 | Setup | Language, theme, first account, opening balance, type/icon/colour; no fake transactions |
| ONB-03 | Persistence | Onboarding not repeated after first account exists |
| TXN-01..06 | Transactions | Income/expense/transfer; all fields; add/view/edit/duplicate/confirmed delete; validation; search + combined filters; date grouping and lazy loading |
| ACC-01..05 | Accounts | Bank/cash/UPI/wallet/debit/credit; CRUD, icon/colour, opening balance, default, archive/reactivate, include toggle, history; linked instrument uses parent ledger; total balance excludes credit, excluded and duplicate linked balances |
| CC-01..05 | Credit cards | Limit, outstanding, available, utilisation, cycle/due, purchases as expense, full/partial bill payment without double expense, local reminders |
| HOME-01..07 | Home | Header (logo, bell + unread, settings), total card with hide, month income/expense, four quick shortcuts, real category donut with month selector and filtered drill-down, recent transactions, FAB, SQL-aggregated summaries |
| BUD-01..05 | Budgets | Monthly category budget, recurrence, duplicate guard, limit/spent/remaining/percent/days/daily allowance, 80/100 thresholds, automatic updates, deduplicated alerts |
| LEND-01..07 | Lending | Lent/borrowed records, principal/account/dates/note, principal excluded from income-expense, partial/full repayments, dashboard totals, overdue, settle only by explicit repayment, reminders |
| EMI-01..06 | Loans | Setup, reducing-balance schedule with high precision and final-installment reconciliation, dashboard, payment deducts account and splits principal/interest, schedule, reminders |
| CAT-01..03 | Categories | 13 expense + 7 income defaults; custom create/edit/icon/colour/archive; no orphan deletion |
| LABEL-01..03 | Labels | Create/rename/recolour/remove; max 5 per transaction; dashboard with income/expense/net/count and day/week/month and no double counting |
| REP-01 | Reports | Income vs expense, category/account/daily/weekly/monthly/cash-flow/custom range; SQL totals; accessible chart alternatives |
| NOT-01 | Notifications | Card/EMI/lending/budget/backup local notifications; in-app centre with read/unread, shortcuts, mark all read, preferences; no lock-screen amounts; reschedule on date change |
| BKP-01..04 | Backup | `.paisaro` file with all tables + versions + timestamp; optional AES-256-GCM with PBKDF2 salt/nonce; validated atomic restore with preview + safety backup; weekly/monthly reminder and last backup date |
| CSV-01..02 | CSV | UTF-8 Excel-compatible export with filters and formula-injection protection; import with mapping, validation, duplicate detection, preview, summary, invalid-row reporting, transfer-safe |
| HLTH-01 | Data health | Detect duplicates, missing refs, invalid amounts, broken ledger/transfer/repayment/loan data; explain; review; never auto-delete |
| SEC-01..03 | Security | Optional PIN/biometric/inactivity lock using secure storage (no false DB-encryption claim); private storage; no internet; disabled cloud backup; erase all data with double confirmation |
| SET-01 | Settings | Appearance, language, default account, visibility, notifications, lock, categories, labels, backup, CSV, health, erase, privacy, terms, about, version |
| THM-01 | Theme | Light/dark/system, immediate, persisted, all screens |
| LNG-01 | Language | Every UI string localized; user data unchanged |
| UX-01 | UI/UX | Premium Material 3, brand tokens, 16dp grid, 48dp targets, 56dp buttons, responsive, required states |
| ANM-01 | Animation | 100–500ms purposeful motion, reduced-motion aware, no leaks, 60fps |
| DB-01 | Database | Versioned non-destructive migrations, FKs, constraints, atomic finance, indexes, migration tests |
| PERF-01 | Performance | SQL aggregation, indexes, pagination, debouncing, off-UI work for backup/CSV, tested at 1k/10k/50k rows |
| TEST-01 | Testing | Unit, integration, widget, 18 mandatory financial regressions |
| DEV-01 | Device | Real-device matrix when hardware is available |
| REL-01 | Release | format/analyze/test, release APK/AAB, manifest without INTERNET, package id, version, secure signing (no committed secrets) |

## Definition of done

All feasible requirements implemented and verified; visible actions work; money is accurate; data is
preserved; tests and analysis pass; no internet permission; release artifacts build; unavailable
hardware/signing credentials reported as blockers rather than claimed.
