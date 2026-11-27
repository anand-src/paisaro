# Paisaro UI refinement and measured performance report

## Outcome and scope
Refined the existing Flutter application in place. SQLite schema remains **11**; no migration, ledger rewrite, seed data, cloud service or authentication change was introduced. Preserved integer-paise accounting, categories, labels, account management, backups, offline operation and the official logo. Reviewed the earlier supplied references, current source and native before/after captures.

## Issues found → fixes
| Finding | Implemented fix |
|---|---|
| Account-type chips were being used as top-level navigation | Removed the entire horizontal filter strip and its state/helper. Types remain in account creation. Archived accounts are accessible through the Accounts overflow menu. |
| Tall account cards, missing-field placeholders and an offline footer | Solid banking surfaces with 18dp corners, 16dp padding and approximately 1.586:1 normal-scale proportions. Optional holder/last-four fields are hidden when absent. Removed offline text. Larger text gets additional height. |
| Repeated selected-account balance panel; linked instruments duplicated parent cash | Removed the repeated balance panel. Independent banks/cards use the native PageView; cash/wallets/linked instruments use compact Other accounts rows. Linked rows do not show a second copy of their parent's balance. Selected history and monthly income/expense remain available. |
| Header actions squeezed the total-balance subtitle | Total is a separate compact, full-width line below the Accounts heading. Add Account has a label at normal supported widths and an accessible icon fallback at large text. |
| Different transaction components in shell destinations | Home, Search, Transactions and Account History now share `TransactionRow`. Preserved stored category icon/color and label data. Expense text is neutral with minus, income green with plus, transfers blue with perspective signs. |
| Decorative stacked/rotated icon surfaces and shadows | Replaced the `GlassIcon` implementation with a single centered Material glyph while preserving its API. No decorative icon layers or gradients. Removed unused Cupertino icon dependency. |
| Bulky destination capsules and central Add layers | Plain 23dp navigation glyphs, small active underline, 48dp Add and 68dp scalable base height. Reduced shadow and clipped blur sigma from 20 to 8. |
| Content could scroll under the floating bar; oversized compensating padding | Scaffold reserves bar height (`extendBody: false`). Scroll padding is an ordinary 24dp, not 120–128dp. Regression checks assert the Accounts viewport ends above navigation. |
| Repeated offscreen module queries on navigation/rebuild | Lazy first construction of secondary tabs; Reports keeps its report Future until filters or data revision change. Existing tab state remains mounted. |
| Full-history queries reloaded unrelated balances, categories, charts and alerts | Dedicated guarded history fetch; filtering/pagination no longer invokes the global refresh. Search/Reports invalidate on actual data revision, not a full-history query. Amount visibility toggles no longer reload the ledger. |
| Long histories built within eager nested Columns | Flattened Transactions and selected-account history into the outer ListView's lazy row children. Search's bounded 10-row preview stays bounded. |
| Expensive blur on weak devices or slow sessions | Android low-RAM capability disables blur. A navigation-local timing callback ignores 20 warm-up frames, then uses 30-frame windows; six raster-budget misses switch only the bar to opaque for that session. No oscillation, persistent telemetry or network traffic. Accessibility and manual opaque modes still work. |
| Generic single-record deletion used the full-database erase warning | Confirmation now accurately says only the selected record is deleted. Destructive financial behavior itself is unchanged. |

### Home and financial correctness
Home contains only Total balance, the calculated amount and visibility toggle in its primary card; the Net icon was already absent and remains absent. Removed the extra account-count line. Balance uses active, included, independent asset accounts, excluding credit limits and duplicate linked balances. Outstanding credit remains separately named on credit cards. Bank/Card information is actual stored metadata; unsupported-bank icons are native fallbacks, not invented bank logos or full numbers.

### Design tokens
`Brand.pageTitle` 27sp/600, `sectionTitle` 19sp/600 and `balanceType` 34sp/600 with tabular figures. Existing screen padding stays 16–20dp. Shared category palette is centralized. Material outline icons, theme semantic colors and bundled Manrope/Devanagari remain. Compact secondary AppBars retain native sizing rather than rebuilding advanced screens. `DESIGN.md` documents current components; older illustrative sidecar panel snippets are not native implementation evidence.

## Measured performance
### Reproducible SQL read counts
Same fixture (60 transactions, two accounts), actual Drift executor SELECT interception, same warm navigation and full-history query sequence:

| Scenario | Before | After | Change |
|---|---:|---:|---:|
| Startup SELECTs | 15 | 12 | 20% fewer |
| Twelve warm tab switches | 12 | 0 | Redundant reads eliminated |
| One full-history text search | 15 | 1 | 93.3% fewer |

Evidence: `verification/refinement/baseline-reads.json`, `after-reads.json`, and the final test log. Regression assertions enforce zero warm-navigation reads and one history-search read. Widget-test elapsed wall time varies with host load and concurrent tests; it is **not** a device latency or FPS comparison.

### Android profile-mode frame timing
`flutter drive --profile` on the API37 x86_64 emulator, 80 in-memory transactions, warmed tab switching and repeated history flings. Timings come from the Flutter engine, not debug widget-test frame durations. Warm-up timing batches are flushed before final measurements.

| Refined implementation sample | Frames | p90 build | p90 raster | Raster frames >16.67ms |
|---|---:|---:|---:|---:|
| Glass, before adaptive fallback | 362 | 5.711ms | 21.152ms | 89 |
| Explicit opaque comparison | 370 | 3.164ms | 16.303ms | 32 |
| Adaptive fallback, before reserved body layout | 368 | 3.319ms | 16.286ms | 34 |
| **Final adaptive + reserved body layout** | **367** | **3.988ms** | **16.615ms** | **37** |

The final sample reports manual opaque preference **false** and blur absent at sample end, exercising automatic fallback. Six build frames also exceeded 16.67ms. Earlier exploratory runs varied considerably (including a better 7.068ms p90 raster observation and a 19.113ms repeat); only reporting the best run would be misleading. Raw repeats and comparisons are retained under `verification/refinement/`.

**Conclusion:** query amplification is measurably reduced, and removing blur helps the sampled raster bottleneck. Final p90 raster is near the 60Hz budget, but about 10% of sampled raster frames exceeded budget. **Locked/sustained 60 FPS is not verified**, nor is physical-phone performance. These emulator comparisons are not a before/after FPS comparison against the old release APK. Native cold-start time was not statistically benchmarked.

## Verification results
- `flutter analyze --no-pub`: **No issues found**.
- Full automated suite: **189/189 pass**, including financial, backup/migration, labels, Search, navigation, keyboard and responsive matrices.
- New UI checks: no type chips, no placeholder/offline text on cards, one visible independent bank balance, 1.586 ratio, cash-scoped history using the shared row, non-overlapping viewport/navigation and low-RAM opaque mode.
- Existing responsive tests cover 320/360/390/412/480, English/Hindi, light/dark and increased text (up to 2×), plus long names/large money. Card height expansion at larger text is deliberate, not fixed-ratio clipping.
- Android native profile integration/driver succeeds. Diagnostic data is in-memory and disposable, never the user's financial database.
- Final release APK installed with `adb install -r` and launched on the emulator. Final native fixtures were created through UI: bank ₹5,000, cash ₹100, credit outstanding ₹500/limit ₹10,000. Total assets remained ₹5,100, not inflated by credit. Cash expense ₹25 resulted in cash ₹75 and total ₹5,075. Shared history/Search shows the real ₹25 expense. Dark cold relaunch retained those records.
- Layout/interaction captures: `screenshots/after/refinement/09`–`16`; `01`–`08` are intermediate checkpoints. `17-release-home.png`, `18-release-accounts.png` and `19-release-search.png` were recaptured after installing the exact final APK (including the corrected deletion copy). Before captures are under `screenshots/before/refinement/`. Profiling tools stage a disposable app; final UI fixtures were recreated after profiling. No physical-phone data was accessed or cleared.
- Mechanical design scan returned `[]`. This is not a manual contrast or accessibility certification.

## Files modified
- Shell/render/data invalidation: `lib/main.dart`.
- Shared tokens/cards/icons/navigation: `lib/app/design.dart`, `glass_icon.dart`, `navigation.dart`, `transaction_row.dart`, `overview.dart`.
- Cached report query: `lib/app/reports.dart`.
- Read-only category metadata aliases: `lib/core/database.dart`.
- Android capability channel: `android/app/src/main/kotlin/app/paisaro/paisaro/MainActivity.kt`.
- Dependency cleanup: `pubspec.yaml`, `pubspec.lock`.
- English/Hindi ARBs and generated localizations.
- Regression tests: `test/refinement_ui_test.dart`, `refinement_performance_test.dart`, updated `account_history_ui_test.dart` and `screens_test.dart`.
- Profile harness: `integration_test/refinement_frames_test.dart`, `test_driver/refinement_driver.dart`.
- Documentation/evidence: `DESIGN.md`, design sidecar shadow/fallback descriptions, README and this report.

## Release files and remaining gates
Artifacts: `dist/paisaro-refinement-release.apk` and `.aab`. Final SHA-256/size records, manifest, signatures, AOT architecture lists and build/test/profile logs are under `verification/refinement/`. APK has no INTERNET permission. Both artifacts are debug-signed **test builds**, not production-signed releases; owner signing credentials remain unavailable.

| Artifact | Bytes | SHA-256 |
|---|---:|---|
| APK | 70,136,867 | `00D40B74F9F77A2FA809BEC64C54A36466B500165D6A192AF9EC8D85F4779547` |
| AAB | 67,985,959 | `BD63ECC29FCC3C7B129E806D86FA16674EFB4BEF9642B98AEA00DB33757C2098` |

Both contain arm64-v8a, armeabi-v7a and x86_64 AOT libraries. APK and bundle signatures verify; self-signed bundle warnings are expected and do not establish Play acceptance.

Not installed on the physical phone during this request. Still open: physical/OEM frame-performance certification, sustained 60 FPS, full manual TalkBack/rendered contrast/large-text coverage on hardware, and previously disclosed biometric/notifications/SAF/file-recovery native gates. No full advanced-module manual recertification or commit/push was performed. No claim that app lock encrypts the database.
