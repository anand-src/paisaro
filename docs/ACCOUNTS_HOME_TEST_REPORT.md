# Accounts/Home update — verification report

## Scope
Existing Flutter app updated in place, not replaced. Home eligibility correction; separated cash-flow cards; expanded account identity/editor; Savings; scoped history; All/Income/Expense controls; Home/Accounts/Reports/Search navigation; reusable layered-glass native icon treatment. See `ACCOUNTS_HOME_UPDATE.md` for reference decisions, privacy and ledger constraints.

## Automated evidence
Full implementation checkpoint: **138/138 tests passed**, clean analysis, APK and AAB built and verified. After screenshot-led refinement, the targeted layout/editor/navigation/history suite passed **66/66**, with clean analysis. Final full-suite and package rebuild results are recorded in the release section below when complete. New tests cover migration from populated schema10, metadata privacy, legacy snapshot restore, Savings, eligible totals, account create/edit/color/exclusion, all new destinations and quick transaction filters.

## Native evidence
Disposable API37 x86_64 emulator. Installed retained V4 then the new APK using `adb install -r`, without clearing data. Live before/after evidence preserved the existing ₹400 balance, ₹500 income and ₹100 expense. Verified holder/last-four editing, primary/accent color persistence, Savings creation with ₹1,000 opening balance, carousel selection and empty scoped history, Search All/Income/Expense, Reports and navigation.

Archive confirmation and reactivation were exercised: Home ₹1,400 → ₹1,000 → ₹1,400; prior history retained and carousel selection resynchronized. Screenshot-led refinements removed duplicate inline editing from Manage, allowed helper text to wrap, exposed selected account icons and freed transaction rows from redundant dates. Screenshots `16`–`28` show the refined build; `29`–`30` show the form/icon selector on a subsequent disposable emulator session. Earlier captures are checkpoints, not all final UI.

The emulator later disconnected; after restarting, its earlier installed app/fixture was absent. No clear/uninstall command was issued. The APK was reinstalled on this fresh disposable session for form inspection. This does not invalidate captured prior update evidence, but final repeat migration/cold-persistence certification across emulator restarts is not claimed. No new build was installed on the user's physical phone as part of this request. Full native Hindi/dark/large-text recapture is not complete; those combinations have automated layout coverage.

## Release and boundaries
Artifact checks are stored in `verification/accounts-update/artifacts.json`, `manifest.xml`, `signing.txt` and `bundle-signing.txt`. The release rebuild overwrites these with final verified hashes. Retained V4 artifacts are not evidence of this update. No production keystore is available; artifacts remain debug-signed test builds. Native frame performance and complete biometric/notification/file-recovery/TalkBack certification remain unverified, not assumed from widget tests.

Currency remains INR-only. Only the final four digits are stored. Account type, opening entry and parent are preserved after creation; metadata/default/eligibility can be edited. Accounts with history are archived, not deleted. Schema11 backups cannot be restored by older V4 binaries; retain backups and do not downgrade the application against the upgraded database.

## Final rebuild checkpoint
- Full final-polish suite passed 138/138; `flutter analyze --no-pub` reported no issues.
- Packaging then failed in `mergeReleaseNativeLibs` with `AccessDeniedException`: generated native-library directories had the Windows ReadOnly attribute. Cleared that attribute on the generated external build target and junction, without deleting source or user records.
- Source review additionally corrected incoming account-scoped transfers to retain the blue transfer role rather than the green income role. Directional `+` is retained, and `account_history_ui_test.dart` now asserts that this row remains a transfer.
- After the transfer-role correction: **138/138 tests pass**, analysis clean, serial release APK and AAB builds succeed. Verified APK and bundle signatures, three AOT architecture libraries in each, and no APK `INTERNET` permission. Full logs are retained in `verification/accounts-update/`.

## Final artifacts
| Artifact | Bytes | SHA-256 |
|---|---:|---|
| `dist/paisaro-accounts-update-release.apk` | 69,761,045 | `BC53387C085E1E7AFC9418A65830693A93D73EEBC77AB622AD055481299FBE5C` |
| `dist/paisaro-accounts-update-release.aab` | 67,690,038 | `477F3D537F98C1F2758CDFF464823751A979BE34C127B59512E01D900A21F33D` |

Both use Android Debug certificate SHA-256 `6e22e5326408ddb33062e906bff530fd4959b8415905ba6964c8526209b6211d`. These are test artifacts, not production-signed releases. Bundle self-signed certificate warnings are expected and do not establish Play acceptance.

Installed this exact final APK with `adb install -r` on emulator-5554. After the transient Android PackageUpdateActivity finished, MainActivity launch returned `Status: ok`, process PID 6228, and screenshot `31-final-apk-launch.png` shows the retained disposable-session ₹1,000 account with no spending. This final launch is separate from the earlier populated v10→v11 update evidence. No physical-phone update performed.
