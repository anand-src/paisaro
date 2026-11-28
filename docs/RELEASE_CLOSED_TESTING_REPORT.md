# Paisaro closed-testing release audit

Date: 27 November 2026. **Verdict: BLOCKED.**

The local candidate builds and automated checks pass, but there is no authorized
upload-signing configuration and native acceptance is incomplete. The artifacts
below are debug-signed diagnostics, **not suitable for Play upload**.

## Scope and baseline

- Repository: `C:\Users\anand\OneDrive\Desktop\Paisaro`, branch `main`.
- Reviewed commit: `9d223b14cab384c0863deabe0a94985a4b3ed033`.
- Working tree was clean at the audit baseline. No project `AGENTS.md` found.
- Audit changes remain local and uncommitted. No push, publication, Play upload,
  visibility change, history rewrite, new signing identity or credential change.
- Flutter 3.47.7 / Dart 3.13.5, Windows; Android emulator 37.2.13.0.
- Baseline: `flutter analyze` clean; `flutter test --reporter expanded` **252 passed**.
- Current candidate: **1.0.1+2**; original application ID `app.paisaro.paisaro`.
- Database verified from code: Drift/SQLite schema **11**, integer paise, balances
  derived from ledger entries, supported migrations retained. No schema change.
- Backup remains format 1, `PAISARO1`, `.paisaro`, optional password encryption;
  staged validation and transactional replacement retained. Secure-storage PIN
  credentials/recovery keys are not included in exported snapshots.
- Existing Indigo/Inter design, INR grouping, offline architecture and navigation
  retained. No dominant-color redesign or network permission was introduced.

## Findings and fixes

Severity describes potential impact, not a claim of a physical-device reproduction.

| Severity / issue | Reproduction | Root cause | Local fix | Verification |
|---|---|---|---|---|
| High: stale authentication unlock | Start auth, explicitly relock or fail credential storage, then deliver old success | Callback was not bound to current auth state | Revision tickets; invalidate on relock/storage failure/background PIN verification | Baseline regressions failed; four session regressions now pass, original auth/session tests retained |
| High: competing fresh-auth prompts | Request protected settings/data action while root gate is active; cancel/retry/return from system dialog | Secondary PIN dialog competed with the root lock overlay | One root gate and one pending challenge; concurrent callers rejected, cancellation returns false, stale tickets ignored | Mocked biometric/lifecycle challenge test; one keypad, no second Dialog, success/failure/cancel checked; physical prompts pending |
| High: Android export verification fails | Export to SAF, then try to read returned location | Installed `android_file_picker` 2.2.1 uses `finishWithSuccess(renamedUri.path)`, losing `content://` and authority | App-owned `saveDocument` bridge returns full URI, writes off UI thread, flushes and reads back exact bytes; Dart re-verifies before atomic success metadata | Native Kotlin compiles; service cancellation/write-failure/real-file tests pass; actual SAF provider flow **not yet verified** |
| Medium: duplicate export dialogs | Invoke Export twice before the next frame | Busy state set only after password dialog | Guard before any await/dialog; repeated Restore also guarded | Baseline UI test found two dialogs; regression now finds one and Cancel re-enables Export |
| Medium: no safe future-EMI editor | Open existing loan; payment flow records a fixed full installment | Scheduled installment had no dedicated editing path | Explicit scheduled installment label and full-payment explanation; future-only editor with preview, validation and optimistic staleness checks | Five DB tests plus eight responsive editor tests; original terms, paid rows, entries and balances unchanged; persisted edit reopens correctly |
| Medium: false Data Health loan warning | Check a valid partly repaid/reprojected loan | Ambiguous aggregate alias `paid` also matched installment column; health logic assumed original schedule length | Compare explicit `SUM(i.principal)`; account for revised future projection metadata | Editing/backup health regressions pass |
| Medium: history layout crash | Expand large-money loan at narrow width and 2x text | `ListTile.trailing` consumes the full available tile width | Stacked amount/details with wrapping date and labelled Paid/Pending icons | Reproduced `Trailing widget consumes the entire tile width`; 320/360/411/600dp, light/dark, 2x tests pass |
| Medium: legacy currency relabel risk | Open an unsupported legacy-currency account and save through INR-only editor | Editor always submits INR | Explicit UI error plus database rejection before any update; no conversion/relabeling | Disposable USD compatibility fixture remains USD and its ledger amount is unchanged |
| Medium: dismiss while financial save runs | Cancel/Back during loan creation/payment | Route could disappear while transaction was active | Cancel disabled while busy, barrier dismissal disabled, PopScope guards Back; save remains single-flight | Code review and full suite pass; native Back timing acceptance pending |
| Low: stale displayed version/docs | Compare About/settings version with release metadata and README schema/security claims | Duplicated version literals and historical documentation | Shared version source, candidate 1.0.1+2, regression test; README distinguishes current/historical evidence and fail-closed recovery | Version regression and clean analysis |

New-dialog intrinsic layout and Future-returning `setState` errors found during
development were corrected before final verification. No original test assertions
were removed. Some newly authored picker widget tests stalled on fake-zone IO;
they were replaced with actual export-service real-file tests, retaining the
rapid-dialog widget regression. These are not native-picker substitutes.

EMI edits **do not change original principal/rate, paid history or account cash**.
Only future unpaid rows and projection metadata change. Preview shows remaining
principal, installment count, future interest, remaining payable and final amount.
Partial payments, additional repayments and settlements are not implemented by
this flow and are not presented as available. Invalid/non-amortizing amounts and
stale editors cannot overwrite the schedule.

## Verification commands and results

Commands ran sequentially for Flutter tests/builds to avoid shared plugin-generation
races. Local logs are under ignored `docs/verification/`; do not treat earlier
failed/targeted logs as final results.

| Command | Result / evidence |
|---|---|
| `flutter gen-l10n` | Generated EN/HI bindings |
| `dart format` on changed Dart/test files | Pass |
| `flutter analyze` | **0 issues**, exit 0; `release-analysis-final.log` |
| `flutter test --reporter expanded` | **278 passed, 0 failed**, exit 0, 3m38s; `release-tests-final.log` |
| `flutter test test/release_backup_roundtrip_test.dart --reporter expanded` | **1 passed**; also included in 278, not additional to it |
| `flutter build apk --release` | Exit 0, 211.1s Gradle; `release-build-apk.log` |
| `flutter build appbundle --release` | Exit 0, 33.1s Gradle; `release-build-aab.log` |
| `py tools/verify_release_archives.py build/app/outputs/flutter-apk/app-release.apk build/app/outputs/bundle/release/app-release.aab` | ZIP CRC pass; AOT present for all 3 ABIs; 8 64-bit libraries per archive pass LOAD/RELRO checks; `release-archives.log` |
| `apksigner.bat verify --verbose --print-certs build/app/outputs/flutter-apk/app-release.apk` | APK v2 signature verifies; Android Debug certificate; `release-apk-signature.log` |
| `aapt.exe dump badging build/app/outputs/flutter-apk/app-release.apk` | Identity/version/SDK/permission inspection; `release-apk-badging.log` |
| `aapt.exe dump xmltree build/app/outputs/flutter-apk/app-release.apk AndroidManifest.xml` | `allowBackup=false`; no debuggable attribute |
| `zipalign.exe -c -P 16 -v 4 build/app/outputs/flutter-apk/app-release.apk` | Verification successful; `release-zipalign.log` |
| `jarsigner -verify build/app/outputs/bundle/release/app-release.aab` | Exit 0, `jar verified`; warnings described below; `release-aab-signature.log` |
| `keytool -printcert -jarfile build/app/outputs/bundle/release/app-release.aab` | Same existing Android Debug certificate |
| `java -jar <bundletool-all-1.18.3.jar> validate --bundle=build/app/outputs/bundle/release/app-release.aab` | Exit 0; `release-bundletool.log` |
| `java -jar <bundletool-all-1.18.3.jar> dump config --bundle=build/app/outputs/bundle/release/app-release.aab` | `PAGE_ALIGNMENT_16K`; `release-bundle-config.log` |
| `git diff --check` | Pass (Windows line-ending warnings only) |

SDK commands above use build-tools `36.0.0` under
`C:\Users\anand\AppData\Local\Android\sdk`. Bundletool was downloaded from the
official Google GitHub release into `C:\Users\anand\AppData\Local\Temp\opencode`;
its SHA256 matches the release asset digest
`a099cfa1543f55593bc2ed16a70a7c67fe54b1747bb7301f37fdfd6d91028e29`.

Build warnings: Java native-access warnings and a missing Cupertino icon-font
family warning. Build succeeds; native visual acceptance is still required.
JDK 26 `jarsigner` additionally warns about the self-signed chain, no timestamp,
POSIX attributes and differing JarFile/JarInputStream signature views (manifest
ordering). Do not describe this as warning-free signing: bundletool validation
passes, but an authorized re-signed candidate must be revalidated, including its
signature and these warnings, before release.

### Automated evidence boundaries

- 26 new tests across eight `release_*_test.dart` files; baseline 252 -> final 278.
- Full suite retains finance, migrations, transaction/accounts/navigation/search,
  CSV, labels, onboarding, lock, backup, contrast and responsive regressions.
  This is **host unit/widget evidence**, not an app-wide physical-device walkthrough.
- New EMI layout matrix: widths 320/360/411/600 logical px, height 850, both themes,
  2x text, reduced-motion flag and simulated 300px keyboard inset. Existing wider
  responsive suite also runs. This does not prove native IME/gesture navigation.
- Real-file host round trip uses disposable bank/cash accounts, expense + label,
  transfer, loan + paid installment; excludes a fixture secret. It verifies all
  exported tables, foreign keys and per-account balances after restoring into a
  clean disk SQLite database and reopening it. This is **not** a clean Android
  install or actual SAF-provider round trip.
- Existing backup tests cover legacy schema-four envelopes, corrupt/checksum,
  wrong password, unsupported formats/columns/tables, staged validation and
  transactional rollback after destination delete. No real financial data used.
- SQL benchmark/contrast JSON files were regenerated by the full test suite;
  SQL timings are not native FPS measurements.

## Devices and native blockers

| Environment | Actual result |
|---|---|
| Windows Flutter test runner | All 278 unit/widget tests pass |
| Isolated AVD `Paisaro_Release_QA`, Android 17/API37, Play Store x86_64, 1080x2400, 420dpi | SwiftShader and host GPU/no Vulkan launches both hit system graphics failures before Paisaro installation; stopped after diagnosis |
| OPPO CPH2531, serial `ROVC6DDMONL78P5P` | Initially connected, contains real user data; no current audit candidate installed, no credentials/data altered; disconnected at final inventory |

Emulator `emulator-5556` reports 4096-byte pages, **not** a 16KB environment.
SurfaceFlinger `RegionSampling` SIGABRT includes
`Assertion failed: !rcEnc->featureInfo()->hasReadColorBufferDma`. Missing package,
activity and settings services prevent app acceptance. Actual attempts:

```text
adb -s emulator-5556 install dist/paisaro-reliability-progress-2026-11-27.apk
  Can't find service: package
  Cannot access system provider: 'settings' before system providers are installed!
adb -s emulator-5556 shell am start -W -n app.paisaro.paisaro/.MainActivity
  Can't find service: activity / Too early to start activity.
```

These are emulator/system failures, **not Paisaro app crashes**. Repo native
performance integration harness could not run meaningfully in this environment.
No new physical biometric, TalkBack, native Back/IME, native notification,
airplane-mode acceptance, clean-install/upgrade or provider round trip is claimed.
Earlier progress artifacts/device reports remain historical only.

## Artifacts and Play configuration

| Item | Verified value |
|---|---|
| APK | `dist/paisaro-1.0.1-2-audit-debug-signed.apk` (copy of `build/app/outputs/flutter-apk/app-release.apk`) |
| AAB | `dist/paisaro-1.0.1-2-audit-debug-signed.aab` (copy of `build/app/outputs/bundle/release/app-release.aab`) |
| APK SHA256 | `1a4a8abf36f9491d185fb30042f0f93c408fe904b39d160c290e4b7df5909483` |
| AAB SHA256 | `3c5d80f51f5ef91b4f7a28fb64cb602466bcfafe475a15501b8080a99431e1e6` |
| Signing | Existing `CN=Android Debug,O=Android,C=US`; no authorized upload key configured (`android/key.properties` absent) |
| Certificate SHA256 | `6e22e5326408ddb33062e906bff530fd4959b8415905ba6964c8526209b6211d` |
| Package / version | `app.paisaro.paisaro` / versionName `1.0.1`, versionCode `2` |
| SDK | compile 37, target 36, min 24 |
| ABIs | arm64-v8a, armeabi-v7a, x86_64, each with `libapp.so` |
| Permissions | RECEIVE_BOOT_COMPLETED, POST_NOTIFICATIONS, USE_BIOMETRIC, VIBRATE, USE_FINGERPRINT, app-internal DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION |
| Privacy | No INTERNET, broad storage or exact-alarm permission; `allowBackup=false` |

Official guidance checked during this audit:

- [Target API requirements](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en): API36 for new apps/updates from 31 August 2026; packaged target 36 matches.
- [16KB page sizes](https://developer.android.com/guide/practices/page-sizes): current page states update enforcement 1 February 2027; static LOAD/RELRO/ZIP checks pass, but 16KB **runtime** remains untested.
- [Personal-account testing](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en): applicable new personal accounts need 12 testers continuously opted in for 14 days before applying for **production**; this is not a prerequisite to begin a closed test after completing app setup.

No Play Console inspection was performed. VersionCode 2 availability, package
ownership, Play App Signing identity, app setup, privacy-policy URL, Data Safety,
content rating, financial-features declarations, testers and pre-launch results
must be confirmed by the authorized owner. Offline behavior does not itself
complete these declarations.

## Changed files

- Android: `android/app/src/main/kotlin/app/paisaro/paisaro/MainActivity.kt`.
- Lock: `lib/core/lock_session.dart`, `lib/app/lock.dart`, `lib/app/pin_panel.dart`.
- Backup: `lib/core/backup_io.dart`, `lib/app/data_tools.dart`.
- Finance/UI: `lib/core/database.dart`, `lib/core/health.dart`, `lib/app/loans.dart`, `lib/app/flows.dart`.
- Version: `pubspec.yaml`, `lib/app/app_version.dart`, `lib/app/settings.dart`, `lib/main.dart`.
- Localization: `lib/l10n/app_en.arb`, `lib/l10n/app_hi.arb`, `lib/l10n/app_localizations.dart`, `lib/l10n/app_localizations_en.dart`, `lib/l10n/app_localizations_hi.dart`.
- Tests: `test/release_auth_challenge_test.dart`, `test/release_backup_interaction_test.dart`, `test/release_backup_roundtrip_test.dart`, `test/release_currency_preservation_test.dart`, `test/release_emi_edit_test.dart`, `test/release_lock_regression_test.dart`, `test/release_responsive_test.dart`, `test/release_version_test.dart`.
- Evidence/docs: `tools/verify_release_archives.py`, `docs/performance.json`, `README.md`, this report. Contrast evidence was regenerated but has no final diff. Ignored logs/artifacts remain local.

## Separate release gates

1. **Signing blocker:** owner-supplied authorized upload signing, identity match,
   re-build and re-verify artifacts/signature warnings. Do not generate a replacement identity.
2. **Native acceptance blocker:** usable disposable emulator/device for cold start,
   lifecycle/timeouts, real SAF export/restore (including cancel/errors), clean
   install and previous-build upgrade with sample-data comparison.
3. **Hardware/accessibility gate:** fingerprint success/cancel/unavailable/lockout,
   PIN fallback, privacy shielding, TalkBack, native IME/Back/safe-area interaction
   and normal app-wide visual walkthrough on an appropriate device.
4. **16KB runtime gate:** install/launch and ledger/backup checks on verified
   16384-byte-page environment; static alignment is not runtime proof.
5. **Owner/Console gate:** confirm version availability, signing enrollment,
   declarations/app setup and closed-test configuration without uploading from
   this audit session.

**Final decision: BLOCKED, not READY.** Automated evidence and diagnostic builds
are available locally; neither signing nor missing native acceptance is waived.
