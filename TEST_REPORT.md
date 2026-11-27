# Paisaro — Test Report

## V4 current test-build verification

**133/133 tests pass; analysis clean; release APK/AAB built and verified.**
Final V4 results, hashes, native captures and open production/native gates:
[`docs/TEST_REPORT.md`](docs/TEST_REPORT.md). Artifacts are
`dist/paisaro-v4-1.0.0-release.apk` and `.aab`, both Android Debug-signed
test builds, **not production-ready**. The V3/V2 sections below are historical.

## V3 final test-build verification

**115/115 tests pass; `flutter analyze` is clean.** Final V3 native emulator
checks, responsive/keyboard matrices, package permissions, signing status and
artifact hashes are in [`docs/TEST_REPORT.md`](docs/TEST_REPORT.md).

V3 APK: `dist/paisaro-v3-1.0.0-release.apk`.
V3 AAB: `dist/paisaro-v3-1.0.0-release.aab`.
Both are **Android Debug-signed test builds**, not production-approved releases.
No final V3 physical-phone verification is claimed. The sections below preserve
the historical V2 results and must not be used as V3 evidence.

Verified on 25 November 2026 in the project root with Flutter 3.47.7 / Dart 3.13.5
(stable) on Windows 11.

## Baseline (before implementation)

| Command | Result | Notes |
|---|---|---|
| `flutter pub get` | pass | dependency resolution completed |
| `flutter analyze` | 2 info, 0 errors | curly-brace lints |
| `flutter test` | 19 / 19 pass | 12 test files |

Baseline coverage included currency parsing/formatting, ledger totals, transfer
atomicity and rollback, edit/delete, linked UPI/debit ledgers, v1→v10 migration,
card purchases/payments, budget thresholds, EMI schedule and payment split,
lending repayments, custom categories/labels, alert deduplication, spending
aggregation, reports, restart persistence, and a narrow-screen widget flow with
Hindi switching.

## Final verification

| Command | Result |
|---|---|
| `dart format .` | pass — 41 files formatted (19 changed) |
| `flutter analyze` | **No issues found** (0 errors, 0 warnings, 0 infos) |
| `flutter test` | **37 / 37 pass** across **17 test files** (~16 s) |
| `flutter build apk --release` | pass — 67,460,583 bytes; AOT `libapp.so` present for all ABIs |
| `flutter build appbundle --release` | pass — 65,651,717 bytes; debug symbols stripped into BUNDLE-METADATA |

The previously failing narrow-screen widget flow now passes after making the
dashboard list state stable across onboarding→dashboard, constraining the
language/theme dropdowns, and guaranteeing the lock configuration load cannot
hang the test.

## Test inventory (17 files, 37 tests)

| File | Focus |
|---|---|
| `core_workflows_test.dart` | first account, post/edit/delete, transfers, balances, v1→v10 migration, restart persistence |
| `backup_test.dart` | every-table snapshot, plain and AES-256-GCM/PBKDF2 envelopes, wrong password, tampering, atomic restore, lending/loan restore, erase + category reseed |
| `csv_test.dart` | canonical headers, BOM/CRLF, filtering, formula-injection prefix, quoted fields, strict date/amount validation, mapping, duplicates, atomic apply, same-ledger transfer rejection |
| `health_test.dart` | healthy ledger, duplicate detection without deletion, broken transfers, category-kind mismatch, invalid amounts, unknown kinds, missing entries |
| `lock_crypto_test.dart` | PIN length rules, salted PBKDF2 hashes, uniqueness, constant-time comparison |
| `lending_test.dart` | repayment ledger links, overpayment rejection, settled IOUs, delete protection |
| `lending_reversal_test.dart` | repayment reversal restores principal and balance; settle-in-full; English/Hindi ARB key parity |
| `emi_test.dart` | EMI schedule, rounding, installment split |
| `budget_test.dart` | monthly limits, thresholds |
| `card_test.dart` | card purchases, bill payments, utilization |
| `group_test.dart` | custom categories and labels |
| `alerts_test.dart` | reminder generation and de-duplication |
| `reports_test.dart` | spending aggregation and report buckets |
| `overview_test.dart` | dashboard totals and spending overview |
| `restart_test.dart` | database reopen with a real temporary file |
| `widget_test.dart` | app smoke test |
| `screens_test.dart` | 360×740 first-account flow, dashboard, More → Settings, language switch, no overflow exceptions |

Localization parity is enforced by a test that compares `app_en.arb` and
`app_hi.arb`: both contain 312 matching, non-empty keys.

## Release artifacts

| Artifact | Path | Size | SHA-256 |
|---|---|---|---|
| APK | `dist/paisaro-1.0.0-release.apk` | 67,460,583 B (64.3 MiB) | `25132298F3915D963E2EC1E5C479A5B2CC1C26621964ADA036D7E9835039F34C` |
| AAB | `dist/paisaro-1.0.0-release.aab` | 65,651,717 B (62.6 MiB) | `3C6CCAE7434066920EEE9BB360749F93CD51390F18661F7D6802EDB978FE74DF` |

### Packaged manifest (APK, checked with `apkanalyzer`)

- Package: `app.paisaro.paisaro`
- Version: `1.0.0` (`versionCode` 1)
- `minSdkVersion` 24, `targetSdkVersion` 36, compiled against SDK 37
- `android:allowBackup="false"`
- Permissions: `USE_BIOMETRIC`, `USE_FINGERPRINT` (transitive from `local_auth`),
  `VIBRATE`, `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, and the app-internal
  `app.paisaro.paisaro.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`
- **`android.permission.INTERNET` is absent** (also confirmed inside the AAB's
  `base/manifest/AndroidManifest.xml`)
- No location, contacts, storage, camera, microphone, SMS, or analytics permissions

`apksigner verify` reports one signer: `C=US, O=Android, CN=Android Debug`.
The AAB contains `BUNDLE-METADATA/com.android.tools.build.debugsymbols/` entries
for each ABI, so Flutter's final debug-symbol check passes.

### Physical-device smoke test

The final APK was installed with `adb install -r` on a connected CPH2531 running
Android 15 (API 35, arm64-v8a), then launched from the launcher.

- Process stayed alive; `MainActivity` was the resumed activity.
- The Transactions screen rendered with the bottom navigation and empty state.
- Logcat contained no `FATAL`, `Fatal signal`, or `E/flutter` entries.

An earlier APK from a stale incremental build was missing `libapp.so` and
crashed at launch with `VM snapshot invalid` / SIGSEGV. A clean release rebuild
restored the AOT snapshot for all ABIs; the verified hashes above belong to the
clean build.

## Build configuration notes

- `flutter_local_notifications` 23.0.4 requires `compileSdk = 37`; the app now
  pins that explicitly in `android/app/build.gradle.kts`. Target SDK remains 36.
- A release APK must contain `lib/<abi>/libapp.so`. A stale incremental build
  shipped without it and crashed at launch (`VM snapshot invalid`, SIGSEGV). A
  clean `flutter build apk --release` restores it; verify the APK contents after
  any suspiciously small build.
- Building an AAB requires Android `cmdline-tools` (`apkanalyzer`) so Flutter can
  verify native debug symbols. The local SDK now has them; the project itself
  does not depend on that tool at runtime.
- Because this checkout lives under OneDrive, Gradle occasionally sees build
  outputs as reparse points (`not a regular file`). Final artifacts were built
  with `build/` temporarily redirected to local disk, then copied to `dist/`.
  If a rebuild hits this, build from a non-synced folder or redirect `build/`.

## Not verified / blocked

- **Production signing:** no keystore or credentials are available. Both
  artifacts are debug-signed test builds and must not be published as-is.
- **Physical Android device:** launch and basic rendering were verified on one
  CPH2531 running Android 15. Biometric prompts, Android SAF file pickers,
  notification delivery, real-device lifecycle auto-lock and a wider device/OS
  matrix were not exercised.
- **Visual QA:** dark/light/system themes and large-text layouts were not
  inspected on a physical display. Theme tokens and responsive constraints are
  covered by code and widget tests only.
- **Accessibility services:** screen-reader traversal was not tested with
  TalkBack. Chart semantics are provided but not device-verified.
- **Airplane mode end-to-end:** inferred from the absence of `INTERNET` and any
  network dependencies, not tested on a device.
