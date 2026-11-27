# V4 verification — test build delivered, production gates open

Baseline: installed V3 build launched and 15 destinations captured/inspected before application changes. Fresh baseline: 115 passing tests. No V3 artifact hash below is V4 proof.

## Current V4 automated evidence
- `dart format .`: completed successfully after correcting a misplaced test import.
- `flutter analyze --no-pub`: **No issues found**, final run 7.4 seconds.
- `flutter test --no-pub --reporter expanded`: **133/133 pass**, final line `00:57 +133: All tests passed!`; retained log `verification/v4/flutter-test.log`.
- Primary responsive matrix: 60 combinations of 320/360/390/412/480dp, English/Hindi, light/dark, 1x/1.5x/2x.
- Existing secondary and keyboard-inset matrices plus new composer, details, navigation, advanced form and credit tests pass in the same full run. Widget keyboard insets do not prove native IME behavior.
- 36 measured theme, tinted-status and worst-case-glass text pairs pass 4.5:1; minimum **4.6156:1**. This measures those tested pairs, not every rendered pixel/control.
- Added visible-form tests cover exact one-paise income/expense/transfer; budget create; lending partial/full repayments; loan creation/installment; category and label creation; Data Health rerun; persisted opaque preference. Credit tests preserve actual 150% utilization at 320dp/2x in both locales.
- Repaired Future-returning setState callbacks in lending/loans/groups/Data Health, archived-category duplicate handling, linked incoming transfer sign, ordinary account totals and explicit semantic navigation tap actions.
- Native profiling remains **Unverified**: three attempts did not produce usable frame timings. See `NATIVE_PERFORMANCE_V4.md` and retained failed-run log. No 60 FPS claim.
- `flutter build apk --release` and `flutter build appbundle --release`: **passed serially**. The earlier `--no-pub` build retained stale integration-test registration; standard builds regenerated release plugin registration correctly. No generated source workaround or production test-plugin dependency was added.

## V4 native and design evidence
Native/API37 emulator: first-account setup, exact expense/income/transfer, selected bank/Pocket balances/history, airplane-mode saves, budget creation and partial/full lending repayments observed. Final APK reinstall retained those newly created fixtures, and cold relaunch retained records. The restarted emulator initially lacked earlier V3 fixtures, so **no V3-to-V4 preservation result is claimed from this walkthrough**. No user data was cleared for it.

Captured all major module destinations, real numeric keyboard, details/menu, glass/opaque modes, all five requested widths, Hindi/dark/1.5x, launcher and supplied-logo splash under `screenshots/after/v4/`. Final correction captures were inspected manually and by a fresh reviewer. Details, initial opaque/transfer and workflow checkpoints taken before the correction rebuild remain checkpoints, not byte-identical final goldens. Primary widths/composer/dark Settings/Pocket and module destinations were refreshed from the final APK. See `ANDROID_NATIVE_V4.md` for exact boundaries.

Fresh review verdict: **ship for the four scored visual corrections**, not whole-app certification. All four resolved; no correction regressions observed. Token-bearing `DESIGN.md` and `.impeccable/design.json` completed. See `V4_FINISH_REVIEW.md`.

Browser research: requested reference/design sites inspected through supported browser tools; access limits documented, research tabs closed. No optional React prototype or Flutter Web target was created; browser research is not native QA.

## V4 release artifacts and privacy
Paths relative to project root. Both are **Android Debug-signed test builds**, not production-ready.

| Artifact | Bytes | SHA-256 |
|---|---:|---|
| `dist/paisaro-v4-1.0.0-release.apk` | 69,547,981 | `36F6C04E5E9437B7878BDAF0E9B0B19E2CE06BE79850C356DD4B4D1A0CECBB9D` |
| `dist/paisaro-v4-1.0.0-release.aab` | 67,483,809 | `10F6054F073CDD945179E47D62784CA88A0D503333774911AB5B4C648CB92EDE` |

Packaged APK manifest has **no INTERNET permission**, `allowBackup=false`, package `app.paisaro.paisaro`, version1.0.0(1), minSDK24/target36/compile37. `apksigner verify --print-certs` passed; certificate Android Debug, SHA256 `6e22e5326408ddb33062e906bff530fd4959b8415905ba6964c8526209b6211d`. AAB JAR verification completed with self-signed and JarFile/JarInputStream consistency warnings; no Play Console acceptance or clean production-signing claim. Evidence: `release-manifest-v4.xml`, `release-signing-v4.txt`, `bundle-signing-v4.txt`, `release-artifacts-v4.json`.

Both archives contain AOT `libapp.so`: arm64-v8a8,782,728 bytes; armeabi-v7a9,732,680; x86_649,044,872. APK installed and executed on x86_64 only. V2/V3 artifacts are preserved separately.

## V4 performance and open gates
Final warm Windows/in-memory SQLite medians(ms),10 samples: 1k history1.282/account1.250/search3.126/spending0.958;10k1.692/1.093/1.728/6.333;50k0.987/0.997/60.593/30.037. Raw `performance.json` owns timestamps/results. These are not phone disk or FPS measurements; 50k substring search remains notably slower.

**Blocked:** owner production keystore and final physical-device/ARM/OEM certification. **Unverified:** frame performance; all-control native matrix; notification delivery/reboot/time-zone/permissions; full biometric/inactivity lifecycle; native file-picker/password backup/restore interruption/CSV flows; complete credit-card/loan native matrix; full manual TalkBack, touch-target and rendered-contrast audit. Core and visible-form automated tests pass but do not close these gates. App lock is not database encryption. No commit/push performed.

Delivery housekeeping: final artifact SHA256 values rechecked after copying.39 after captures inventoried in `verification/v4/capture-inventory.json`;15 V4 before captures and V3 evidence preserved. Temporary `build/` junction was verified and removed nonrecursively; its external generated target and `build_before_v3_225706` remain intact. No broad cleanup or user-data deletion performed.

## Historical V3 test report

Date: 2026-11-25. Status: V3 implementation/test-build verification completed for the scope below; not production-approved.

## Completed evidence
- Final complete suite: **115/115 pass**. Includes the existing 37 regressions.
- Primary responsive matrix: **60/60 pass**, all five requested widths, English/Hindi, light/dark, **1x/1.5x/2x** text. Fixed header, row amount, status, legend, account card, section action, bottom navigation and version-footer overflow.
- Secondary matrix: **8/8 pass**, 320/480 widths, English/Hindi, light/dark, 1.5x; 11 pages per configuration. Includes populated budgets, categories, reports and expanded lending/loan records. Fixed budget summary/status footer overflow.
- Keyboard-sheet matrix: **8/8 pass**, 320/480, English/Hindi, light/dark at **2x**, simulated 280px keyboard inset, transaction/account composer.
- Linked-UPI UI regression: **1/1 pass**, correct incoming/outgoing/net totals from parent-bank entries and account-scoped history. Settings privacy switch regression passes in the full workflow test.
- Query benchmark: **1/1 pass**, disposable 1k/10k/50k datasets. Raw results in `performance.json` (rerunning overwrites timestamp/results).
- Final `flutter analyze --no-pub`: **No issues found**. Final full test log ended `+115: All tests passed!`.

## Final measured benchmark run
Warm-query medians in milliseconds, Windows in-memory SQLite, 10 samples; not disk/phone/FPS claims:

| Rows | History 30 | Account 30 | Search 30 | Spending |
|---:|---:|---:|---:|---:|
| 1,000 | 0.430 | 1.157 | 1.078 | 0.396 |
| 10,000 | 0.497 | 0.331 | 0.468 | 2.996 |
| 50,000 | 0.428 | 0.216 | 26.990 | 14.490 |

50k substring search is visibly costlier than indexed history; no constant-time search claim is made. Timing variations and warm-cache effects explain nonmonotonic results.

## Native Android evidence
Android API 37 x86_64 emulator (`emulator-5554`), 540×1200 screenshot pixels with density override 240 = 360×800 logical display. System font scale 1.0. Light/dark and English/Hindi were visually inspected. The CPH2531 connected intermittently, but **no final V3 physical-phone smoke test is claimed**.

- Installed with `adb install -r`; existing emulator account survived and the recorded expense survived another update and cold launch.
- Recorded a ₹125 expense through the numeric-keyboard composer; inspected Transactions and the details sheet.
- Added a separate zero-balance Pocket cash account; swiped to it and confirmed empty history, while the bank account retained its expense. Evidence: `13-pocket-history.png` plus UI hierarchy.
- Inspected all four primary tabs, Settings Hindi/dark, loan empty state, launcher icon and cold-start splash. No fatal exception, SIGSEGV or `E/flutter` line found in the inspected recent logcat windows; this is a bounded smoke check, not long-duration crash proof.
- Before/after images: `screenshots/before/` and `screenshots/after/`. Core primary captures were refreshed from the final APK. Some auxiliary keyboard/dark captures were taken immediately before the final minor navigation-label/amount-alignment refinement; they are visual checkpoints, not byte-identical final-build goldens.
- Fixture data exists only in tests/disposable emulator, not as startup data in the app. No physical-device data was erased.

## Final artifacts
All paths relative to the Paisaro project root:

| Artifact | Bytes | SHA-256 |
|---|---:|---|
| `dist/paisaro-v3-1.0.0-release.apk` | 69,286,021 | `66BA4034D24B707EA99D8CE4C10463D1619A09D580B9A0AD94E436D165CBD8E8` |
| `dist/paisaro-v3-1.0.0-release.aab` | 67,368,373 | `7217262CA3EC86C5ABEA386935C20B6001D7AE0231E59C6C8C5B5295C69BAFE4` |

`apkanalyzer` final APK manifest: package `app.paisaro.paisaro`, version 1.0.0 (1), min SDK 24, target SDK 36, compile SDK 37; **no INTERNET permission**. Launcher and round-icon resource references present. See `release-manifest.xml`.

APK `apksigner verify --print-certs` passed. Certificate: **Android Debug**, SHA-256 `6e22e5326408ddb33062e906bff530fd4959b8415905ba6964c8526209b6211d`. AAB JAR signature verification performed with the Android Studio JBR; output includes self-signed certificate and JarFile/JarInputStream consistency warnings. This is not a clean production-signing validation or Play Console acceptance test. See `release-signing.txt` and `bundle-signing.txt`. Both artifacts remain test builds.

Both archives contain `libapp.so` for arm64-v8a (8,717,192 bytes), armeabi-v7a (9,667,144), and x86_64 (8,913,800). APK installed and ran on x86_64; ARM execution is not verified for this final build. Earlier V2 artifacts are preserved separately and are not V3 evidence.

## Open gates
Production keystore; final physical-device/ARM smoke; full native notification/biometric/file workflow coverage; TalkBack/contrast/touch-target audit; real-device scrolling/frame measurements; broader Android/OEM launcher-mask/themed-icon matrix. Two-times layout tests passed, but do not prove a complete accessibility audit. No browser-native equivalence or assumed FPS claims are made. The project has no established web target; native SQLite/platform behavior was tested through Flutter tests/ADB, not browser emulation.
