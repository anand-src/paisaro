# Paisaro V4 — pre-implementation audit

Audited 25–26 November 2026, before changing application code. Governing brief: user-supplied Master PRD V4.0; previous financial/privacy requirements remain binding. V3 reports preserved under `archive/v3/`.

## Evidence
- Launched installed V3 APK on API 37 x86_64 Android emulator; no real user database was reset.
- Navigated Home, Transactions, Accounts, More, Budgets, Lending, Loans, Categories, Labels, Reports, Reminders, Backup, CSV, Data Health and Settings. Captured 15 native screenshots under `screenshots/before/v4/` and manually inspected a contact sheet. This does not prove every nested action or OS permission workflow.
- Reviewed main shell, sheet flows, theme, localization, bundled fonts, v10 schema/migrations, ledger, prior PRD/README and 22 test files. Prior verified baseline: 115 tests; fresh baseline rerun started separately.
- Reviewed all four supplied Mobbin screenshots and the official logo. The new inline transaction reference was visually inspected: centered amount, quick account/category selection, quiet field groups and a persistent bottom action. Adapt currency to INR and retain Expense/Income/Transfer, rather than copying its PKR/bank branding.
- Previously supplied local videos were unrelated classroom/game recordings; no Paisaro recording or new accessible recording link was provided. Do not infer app behavior from those videos.

## Classification
| Requirement | Baseline status | Evidence / action |
|---|---|---|
| Offline ledger, paise, SQLite migrations | Complete in implementation | Preserve v10 and atomic writes; regression coverage exists |
| Primary navigation | Partial | All destinations work; current flat bar is not glass; labels are only 9.5sp |
| Glass/opaque fallback | Missing | Implement bounded blur, high-opacity tint and user-selectable fallback |
| Add Transaction V4 | Partial | Working save logic; dropdown-heavy, left amount 32sp, generic Save, single-line note, no live required-field gating |
| Account history | Complete for existing query | Native selected bank/cash showed correct isolation; retain linked-instrument guard/tests |
| Account income/expense summaries | Broken classification | Current account entry totals include transfers under Income/Expense; exclude transfer/principal from ordinary summaries, keep history intact |
| Transaction details | Partial | Structured scrollable sheet works; actions inline instead of requested accessible overflow menu |
| Account carousel | Partial | Swipe and selection work; replace fixed-height/ornamental treatment with restrained adaptive cards; cap indicators for many accounts |
| Branding | Partial | Official icons/splash installed; in-app logo uses cover rather than contain |
| Category presentation | Partial | Category list incorrectly reuses bank/account glyph choices; use category-specific outline icons |
| Home | Partial | Real balance/chart, but large empty/chart surface and decorative gradient; improve hierarchy/density |
| Advanced financial modules | Partial / Unverified | Implemented and core-tested; inconsistent surfaces and empty-state copy; nested native workflows require deeper checks |
| Reminders/biometrics/file dialogs | Unverified | Visible destinations open; native delivery, enrollment/error and restore interruption not proven |
| Light/dark/Hindi/large text | Partial | V3 60-case matrix passes; V4 typography/glass/chips require fresh tests and captures |
| Contrast/TalkBack | Unverified | Token choices not sufficient evidence; add measured token contrast and semantics/target tests, disclose manual TalkBack gaps |
| Production signing/device matrix | Blocked | Debug keystore only; physical phone currently absent |

## Prioritized repair plan
1. V4 design contract/tokens; preserve financial architecture and reference boundaries.
2. Glass bar with 11–12sp labels, adaptive two-line labels/large-text sizing, 54dp Add, bounded blur and opaque switch.
3. Centered INR input; account/destination/category chips; exact validation; five unique labels; multiline note; contextual 56dp Save above keyboard.
4. Details overflow, ordinary account summaries, selected-account synchronization and carousel indicators.
5. Individually refresh remaining module hierarchy/empty states/glyphs and settings; keep existing workflows.
6. Full regressions, native captures, frame timings, contrast, final artifacts and privacy/signing inspection. Unknown behavior stays Unverified, never Complete by assumption.
