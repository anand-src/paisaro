# Paisaro — Development Checklist

Legend: [x] done · [~] partial · [ ] missing · [!] blocked externally

## Phase 0 — Audit
- [x] Inspect structure, schema, models, services, screens, l10n, Android config, tests
- [x] Record toolchain and baseline commands
- [x] Create PRD.md, AUDIT_REPORT.md, IMPLEMENTATION_PLAN.md, DEVELOPMENT_CHECKLIST.md, TEST_REPORT.md
- [x] Classify every requirement (COMPLETE/PARTIAL/MISSING/BROKEN/UNVERIFIED/BLOCKED)

## Phase 1 — Core + home
- [x] Fix 2 analyze info lints
- [x] Home settings shortcut
- [x] Notification bell unread indicator
- [x] Four quick-access shortcuts (Budgets, Lending, EMI, Labels)
- [x] Paged account carousel with indicator
- [x] Donut slice drill-down to filtered history
- [x] Branded onboarding with language/theme choice

## Phase 2 — Financial modules
- [x] EMI calculator UI from existing schedule engine
- [x] Loan progress, total repayment, next due
- [x] Lending totals, settle-in-full, repayment reversal
- [x] Reports income/expense chart + accessible alternative
- [x] Notification centre mark-all-read + module shortcuts

## Phase 3 — Data
- [x] Backup snapshot of every table + schema/format/version/timestamp
- [x] Optional AES-256-GCM + PBKDF2 password protection
- [x] Restore validation, preview, safety backup, atomic replacement
- [x] Last-backup date + reminder integration
- [x] CSV export (UTF-8, filters, escaping, formula-injection protection)
- [x] CSV import (mapping, validation, duplicates, preview, summary, invalid rows)
- [x] Data health checks with explanations; no auto-delete

## Phase 4 — Security and settings
- [x] Settings hub with required sections
- [x] PIN lock with salted PBKDF2 hash in secure storage
- [x] Biometric unlock with graceful fallback
- [x] Inactivity auto-lock
- [x] Erase all data with typed confirmation and notification cancellation
- [x] Offline privacy policy, terms, about, version
- [x] Disclose that app lock does not encrypt the database

## Phase 5 — Quality
- [x] English + Hindi strings for every new surface (312 matching keys; parity test)
- [~] Dark/light/system: theme tokens applied; no physical visual QA pass
- [~] Empty/loading/error/validation/disabled/confirmation states implemented; core paths tested
- [x] No custom animation controllers; only Material/fl_chart default motion
- [~] Primary buttons use a 48×56 minimum via theme; all targets not device-audited

## Phase 6 — Verification
- [x] Unit/integration tests: backup, CSV, health, lock hash, erase, lending reversal
- [x] `dart format .` — 41 files formatted
- [x] `flutter analyze` — No issues found
- [x] `flutter test` — 37/37 pass across 17 files
- [x] `compileSdk = 37` set for flutter_local_notifications 23
- [x] Release APK + AAB build (debug-signed), artifacts copied to `dist/`
- [x] APK/AAB manifest inspected: no INTERNET, `allowBackup=false`, USE_BIOMETRIC present
- [x] Clean rebuild verified AOT `libapp.so`; APK installed and launched on CPH2531 / Android 15
- [x] AAB debug-symbol check passes (symbols under BUNDLE-METADATA)
- [x] TEST_REPORT.md and README.md refreshed with measured results

## Phase 7 — Blockers
- [!] Production signing keystore/credentials unavailable (debug-signed test artifact only)
- [!] Broader physical Android device/OS matrix unavailable (one CPH2531 Android 15 smoke test completed)
