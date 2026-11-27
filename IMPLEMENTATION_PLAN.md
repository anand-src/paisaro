# Paisaro — Implementation Plan

Derived from `AUDIT_REPORT.md`. Work proceeds phase by phase; analysis and tests run after each.

## Phase 0 — Audit (complete)

- Toolchain: Flutter 3.47.7, Dart 3.13.5.
- Baseline: `flutter pub get` OK, `flutter analyze` 2 info lints, `flutter test` 19/19 pass.
- Schema version 10; no destructive migrations detected.

## Phase 1 — Core completion and dashboard

1. Fix the two `curly_braces_in_flow_control_structures` infos.
2. Home header: settings shortcut, notification bell with unread dot.
3. Four quick-access shortcuts (Budgets, Lending, EMI, Labels) that open real screens.
4. Swipeable account cards using `PageView` plus page indicator.
5. Money reveal/hide animation and reactive refresh after module changes.

## Phase 2 — Financial modules polish

1. EMI calculator screen/dialog using the existing high-precision `schedule()`.
2. Loan details: progress, total repayment, outstanding, next due (already partly present).
3. Lending: explicit "settle in full" repayment and deletion/reversal of repayments.
4. Reports: accessible income-vs-expense bar chart plus existing aggregations.
5. Notification centre: mark-all-read, module shortcuts, unread counts.

## Phase 3 — Backup, CSV, health

1. `lib/core/backup.dart`: table snapshot, versioned envelope, optional AES-256-GCM with PBKDF2,
   decode/validate, counts preview, atomic restore, last-backup metadata.
2. `lib/core/csv_io.dart`: canonical export with formula-injection protection and filters; import
   parser, validation, duplicate detection, preview summary.
3. `lib/core/health.dart`: duplicate, orphan, invalid amount, transfer, repayment and loan-schedule
   checks with explanations; no automatic mutation.
4. UI pages for backup/restore, CSV import/export, data health.

## Phase 4 — Security and settings

1. Settings hub with all required sections.
2. PIN + biometric + inactivity lock via `flutter_secure_storage` and `local_auth`
   (`FlutterFragmentActivity`, `USE_BIOMETRIC`), clear non-encryption disclosure.
3. Erase all data with typed confirmation, notification cancellation, secure-storage reset.
4. Offline privacy policy, terms, about and version.

## Phase 5 — Localization, theme, UI finishing

1. Add all new strings to `app_en.arb` and `app_hi.arb`; regenerate localizations.
2. Verify dark mode and Hindi across new screens.
3. Empty/loading/error/validation/disabled/confirmation states for every new screen.
4. Reduced-motion-aware, bounded animations.

## Phase 6 — Verification

1. New unit/integration tests: backup plain/encrypted/wrong password/atomic restore, CSV
   export/import/duplicates, health checks, PIN hashing, erase; update widget flows.
2. `dart format .`, `flutter analyze`, `flutter test`.
3. Release APK/AAB, packaged-manifest inspection (no INTERNET), documentation refresh.

## Phase 7 — Blockers handled explicitly

- Production signing requires a keystore and credentials that are not available; build remains
  debug-signed and is reported as a test artifact, not a production release.
- Physical-device verification is unavailable in this environment; all software-level checks are
  completed and the remaining device matrix is recorded in `TEST_REPORT.md`.
