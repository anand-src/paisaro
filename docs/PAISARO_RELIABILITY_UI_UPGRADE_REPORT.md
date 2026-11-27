# Paisaro reliability and Indigo UI upgrade

## Status — implemented progress build, NOT final acceptance

Verified on 2026-11-27. **252/252 tests passed**, clean `flutter analyze`,
release-mode APK and AAB built. They are **debug-signed test artifacts** and
were **not installed on the phone**. Flexible loan repayments and native-device
acceptance remain open. Do not represent this build as the completed brief.

## Verification checklist
Checked software items mean implementation plus the evidence stated below,
not physical-device certification. Unchecked items are not claimed complete.

- [x] Inspect current lock, secure storage, loan ledger, backup envelope and theme.
- [x] Fail-closed configuration/session policy and single-flight biometric helper tested.
- [x] Legacy/new PIN verification, masked keypad and persistent throttling tested.
- [x] Fresh-authentication guards added to lock changes and erase; native flow pending.
- [x] Configurable 0/30/60/300/900-second auto-lock; legacy 30 minutes retained.
- [ ] Native enrolled-device fingerprint success/cancellation verification.
- [x] Checksummed full snapshot and byte-for-byte write verifier; timestamp follows verification.
- [x] Legacy unsigned envelope and schema-four missing-table fixture restored.
- [x] Restore preview, mandatory encrypted private recovery and recovery-restore action.
- [x] Corrupt/unrelated backups, malformed columns, short writes and transactional rollback tested.
- [ ] Native Downloads/Documents/cloud-provider picker round trips and picker cancellation.
- [ ] Actual device low-storage failure and process-death restore interruption.
- [x] Custom EMI, zero-interest, term/final-payment calculation and backup reconciliation tests.
- [ ] Partial/additional/advance/principal-prepayment/settlement allocation and reversals.
- [ ] Full loan details/edit/payment-history upgrade.
- [x] INR currency selector removed; existing INR validation/account regression tests pass.
- [x] Unsupported non-INR backup records rejected without conversion or destination writes.
- [x] Central Indigo/slate themes and local Inter/Devanagari fallback implemented.
- [x] Existing contrast test retained at 4.5:1; accessible near-token text colors pass.
- [x] Local profile name/email persistence and backup round trip tested; bounded local-photo picker implemented.
- [x] Settings security/data/destructive grouping separated; existing navigation tests pass.
- [x] Full regression suite, analysis, APK/AAB and artifact checksums.
- [x] Eight real-font Flutter-widget captures and scoped independent UI review.
- [ ] Native screenshots, full TalkBack/IME/system-Back/physical biometric acceptance.
- [ ] Reconcile historical DESIGN.md/sidecar with the superseding design direction.
- [ ] Production signing and complete acceptance of all requested requirements.

## Confirmed causes in the previous implementation
- Lock lifecycle counts `inactive` as background and may relock on a resume with
  no timestamp. Biometric authentication has no concurrent-request guard and its
  own lifecycle events are not accounted for.
- Secure-storage errors currently return a disabled configuration (fail-open).
  Settings can change/disable the lock without fresh credential verification.
- The locked UI replaces the navigator subtree and has no explicit Material
  text baseline, consistent with route loss and debug text-underline artifacts.
- Backup plain payloads have no checksum. Snapshot reads are not a single
  database transaction; restore interpolates unvalidated column identifiers.
  Restore catches unrelated I/O/database errors as “invalid backup.” Last-backup
  metadata is set after the picker returns, without independently reading back
  the saved document.
- Existing backups use PAISARO1, format 1, `.paisaro`, with optional AES-GCM.
  The reported failing file itself is not supplied, so its exact failure is not
  presumed. No destructive testing will use the physical phone's records.
- Loans persist a fixed schedule and only allow the next full installment.
  Financial flexibility must preserve principal/interest linkage and reversals.

## Database policy
Schema remains **11**; no tables/columns were migrated and no existing financial
rows were rewritten. Custom EMI produces the actual schedule using the existing
installments table. The original requested months, principal and rate remain in
loans. Optional `loan_custom_emi/<id>` metadata in the existing settings table
keeps the selected EMI and lets Data Health validate the actual schedule length
without falsely flagging a custom term. It is saved atomically with loan creation
and is included in backups. Profile settings use the same existing mechanism.

Integer-paise/BigInt calculation remains authoritative. Automatic calculation is
unchanged. Custom EMI must amortize and finish within 600 payments; it cannot
silently capitalize interest or create an unexpected balloon. Progress now uses
repaid principal, not a count divided by the originally requested term.

Security credentials/attempt state and recovery passwords stay in secure storage,
outside exported financial preferences. Unsupported foreign-currency imports are
rejected with an explanation; they are never relabeled or converted to INR.
No new packages, mandatory network behavior, login or cloud storage were added.

## Backup implementation and verification

- Retains `.paisaro`, `PAISARO1` envelope and format 1. New payloads carry canonical
  SHA-256 integrity metadata and explicit compatibility information. SHA-256 detects
  corruption; it is not a signature or proof against a deliberate file editor.
- Password protection retains salted PBKDF2 and AES-256-GCM. Plain backups remain
  explicitly sensitive. Legacy files without a checksum are identified in preview.
- Snapshot reads use one database transaction and include accounts, categories,
  events, entries, supported settings, cards, budgets, labels/event labels, IOUs,
  IOU payments, loans, installments and alerts. Derived views need no separate copy.
- Android content URIs are read via the platform content resolver on a worker
  thread, without broad storage permissions; the native reader has a 64 MiB cap.
- Export reads the saved document back and compares all bytes before updating
  last-success metadata. A provider that cannot be read back reports failure,
  rather than claiming the export was verified.
- Restore validates checksums, compatibility, identifiers, column types and
  references. It stages insertion in a disposable SQLite schema before touching
  the destination, then writes in one transaction with FK/integrity checks.
- Every confirmed restore first creates a flushed, verified AES-GCM recovery
  file in private app storage. Its random password remains in secure storage.
  Failure prevents restore. The UI can preview/restore that recovery copy.
  Erase-all-data also invalidates its key and removes its narrowly scoped files.

Evidence: existing `backup_test.dart` plus ten new `backup_reliability_test.dart`
tests cover round trips, loans and balances, legacy schema-four envelope,
checksum tampering, unknown/injected identifiers, foreign keys, noninteger money,
secret filtering, short/corrupt/inaccessible writes, encrypted recovery and a
destination trigger that aborts AFTER deletion and proves rollback restores the
original records. A trigger-induced abort is not a physical power-loss test.

Still unverified: the user's particular failing backup file, Android provider
interoperability, low-storage behavior on hardware and process-death recovery.
The generic error screenshot alone does not identify the original file failure.

## Authentication implementation and verification

- `LockSession` owns monotonic background timing and authentication phase.
  `inactive` shields content but does not start the pause timer. Authentication
  completion clears stale background timing; no navigation event triggers a lock.
- The navigator remains mounted behind an opaque, input-blocking, semantics-hidden
  privacy shield. Secure-storage failures stay locked and expose a retry action.
- Biometric requests use a shared guard, support/enrollment checks and explicit
  invocation. Cancellation/unavailability leaves the PIN available; there is no
  automatic retry loop. Android biometric permission and FragmentActivity already
  existed and were NOT assumed to be the cause.
- New PINs use one secure-storage JSON salt/hash bundle; legacy PBKDF2 salt/hash
  remains readable. Five failures start persistent exponential backoff capped at
  15 minutes. PIN values are neither logged nor exported.
- Settings require fresh authentication for existing credentials before enabling,
  disabling, replacing PIN, changing biometrics or timeout. Erase and restore are
  guarded too. Enabling biometrics additionally requires a successful enrollment
  check and real authentication result.

Evidence: nine new pure-session tests and fifteen new authentication tests cover
legacy/new credentials, persisted throttle, storage errors, exact legacy/30-second
timeouts, single-flight mock biometrics, cancellation, missing enrollment,
navigator preservation and keypad layout at 320/360/393/412dp with 2x text in both
themes. Mock authentication results are NOT fingerprint hardware verification.
Fresh-settings flows still require native interactive acceptance.

## UI and visual evidence

Global primary/surface tokens now use the requested Indigo/slate values. The
existing rupee-and-leaf logo and user-chosen account/label swatches are retained.
Inter is bundled from google/fonts `ofl/inter`, with SIL OFL license bundled and
registered in the license registry. Hindi keeps local Noto Sans Devanagari.

The supplied secondary #64748B measured 4.41:1 against #F5F6FA; body foreground
uses #627187. Expense text uses #D72525 on light backgrounds instead of the
slightly failing #DC2626. The requested palette constants are retained; text
variants improve accessibility rather than lowering test assertions.

After captures: `docs/screenshots/reliability-widget/` contains light/dark lock,
backup, empty-account loan form and populated custom-EMI form (393 x 852).
They are real Flutter widget renders with bundled fonts, not native screenshots.
The populated form uses an explicitly labeled disposable test fixture only.
Historical before references: `docs/screenshots/before/v4/07-loans.png`,
`12-backup.png`, `15-settings.png`; these are older archived baselines, not newly
captured before images from the currently installed phone build.

Independent scoped review requested two fixes: actionable missing-account state
and an explained date. Both were recaptured and judged resolved. The verdict was
**pass for those two findings at captured-widget UI scope**, not complete design,
financial, accessibility or release certification. Current direction is recorded
in `docs/RELIABILITY_DESIGN_DIRECTION.md`; historical DESIGN.md remains pending.

## Test and build results

| Command/check | Result |
|---|---|
| `flutter gen-l10n` | Passed |
| `flutter analyze` | No issues |
| `flutter test --reporter expanded` | **252 passed**, including original assertions |
| `flutter build apk --release` | Passed |
| `flutter build appbundle --release` | Passed |
| APK `apksigner verify --print-certs` | Verified; Android Debug signer |
| AAB `jarsigner -verify` | `jar verified`; self-signed/stream-order warnings |
| APK manifest permissions | No INTERNET or unrestricted storage permission |
| APK/AAB archive inspection | Inter/license and 3 AOT ABIs present |
| Phone install/data/credentials | Not touched |

An earlier concurrent test/build attempt produced a stale integration-test plugin
registrant and failed APK compilation. Sequential regeneration/build succeeded;
do not run Flutter tests and Android release generation concurrently here.
Gradle/JDK and Cupertino font-lookup warnings remain non-fatal build warnings.
Drift debug warnings in multi-database fixture tests were not suppressed; the
staging database uses its own independent memory executor.

## Progress artifacts (not final production release)

- `dist/paisaro-reliability-progress-2026-11-27.apk`
  - SHA-256: `7C3FA2A262951E30195D040FD59CB1E678BCC1C7A4F5582E68391A28668ADE45`
- `dist/paisaro-reliability-progress-2026-11-27.aab`
  - SHA-256: `75AB7D4ED4CFA62F86ED36D17C56824E12F1FD81DF08A651CDA07DE604F5F94A`

The release build type still uses the pre-existing Android Debug signing setup.
No production keystore was available. Previous dist artifacts were preserved.

## Modified/added files for this upgrade

This is the known task edit inventory, not a claim about unrelated working files.

- `lib/main.dart`
- `lib/app/lock.dart`, `lib/app/pin_panel.dart`, `lib/core/lock_session.dart`
- `lib/core/backup.dart`, `lib/core/backup_io.dart`, `lib/app/data_tools.dart`
- `lib/core/emi.dart`, `lib/core/database.dart`, `lib/core/health.dart`, `lib/app/loans.dart`
- `lib/app/design.dart`, `lib/app/navigation.dart`, `lib/app/flows.dart`
- `lib/app/settings.dart`, `lib/app/profile.dart`
- `lib/l10n/app_en.arb`, `app_hi.arb`, generated `app_localizations.dart`,
  `app_localizations_en.dart`, `app_localizations_hi.dart`
- `pubspec.yaml`, `assets/fonts/Inter.ttf`, `assets/fonts/Inter-OFL.txt`
- `android/app/src/main/kotlin/app/paisaro/paisaro/MainActivity.kt`
- `test/flutter_test_config.dart`, `test/auth_reliability_test.dart`,
  `test/lock_session_test.dart`, `test/backup_reliability_test.dart`,
  `test/custom_emi_test.dart`, `test/profile_test.dart`,
  `test/reliability_visual_test.dart`, `test/contrast_test.dart`
- This report, `docs/RELIABILITY_DESIGN_DIRECTION.md`,
  `docs/reliability-tests.log`, regenerated contrast/performance evidence,
  `docs/screenshots/reliability-widget/*.png` and its README, progress artifacts.

## Remaining work before final acceptance

1. Flexible repayments need a tested allocation/history representation and atomic
   editing/deletion/reversal paths. Existing full-installment payment remains;
   custom EMI is not a substitute for partial/additional/prepayment/settlement.
   No unsafe ledger mutation was added just to make those controls appear.
2. Complete loan details/edit/history actions, status/remaining-payable estimates
   and corresponding duplicate/reversal/account reconciliation tests.
3. Exercise enrolled physical-device biometrics, real file pickers/storage
   providers, low storage, PIN fallback/security settings, IME, system Back and
   TalkBack. `adb devices -l` showed no connected devices during this run.
4. Add missing native before/after and fresh performance evidence. No 60-FPS
   claim is made for this build.
5. Reconcile historical design documentation and perform full acceptance review;
   supply production signing credentials for an actual distribution release.
