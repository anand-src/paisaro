# V4 Android-native evidence

Device: API 37 x86_64 emulator `emulator-5554`, override 540×1200 pixels / density 240 = 360×800 logical. Additional Home captures at 320/390/412/480dp; settings restored to the 360dp baseline afterward. No final ARM/OEM/physical-phone certification.

## Observed interactions
- Installed V4 release APK with `adb install -r`; launched successfully. Reinstalled the final corrected APK the same way; newly created fixture accounts/records remained visible.
- The restarted emulator opened onboarding rather than the earlier V3 fixtures. No destructive clear/uninstall was requested or run in this V4 walkthrough. Because fixtures were absent, **this session does not establish V3-to-V4 update-data preservation**.
- Created disposable Everyday bank with ₹25,000 opening balance and Pocket cash with zero opening balance using native forms.
- Recorded expense ₹125.25 / Food & Dining, income ₹1,000 / Salary and transfer ₹200 from Everyday to Pocket. Income and transfer were saved with emulator airplane mode enabled; no financial API was used.
- Observed eligible total ₹25,874.75, bank balance ₹25,674.75 and Pocket ₹200. Parent ordinary summary showed ₹1,000 income / ₹125.25 expense, not ₹200 transfer income/expense. Pocket history showed incoming +₹200 and its ordinary income/expense remained zero.
- Opened transaction details and Edit/Duplicate/Delete menu. Native amount/menu presentation captured. Confirmed deletion is covered in the full widget workflow; destructive native deletion was not performed on these retained records.
- Cold force-stop/relaunch retained newly created accounts and records; Hindi preference also persisted through a cold relaunch.
- Toggled opaque navigation on and off through Settings. Captured light English, Hindi, dark/1.5x Settings/Home, and real decimal Gboard keyboard with Save above IME. Emulator Gboard initially used its hardware-keyboard floating toolbar; explicitly showing the on-screen keyboard supplied the actual IME evidence.
- Opened Budgets, Lending, Loans, Categories, Labels, Reports, Reminders, Backup, CSV, Data Health and Settings. Reran Data Health through the visible button.
- Created a ₹500 monthly budget through the native form.
- Created a ₹100 test lending record, recorded a ₹25 partial repayment and settled the remaining amount via Settle in full. Native form validation correctly rejected earlier incomplete attempts; only corrected successful states are named `*-created` captures.

All records here are disposable emulator fixtures; production startup contains no test-account seed.

## Evidence locations and boundaries
`screenshots/after/v4/` contains named captures. Primary widths, Hindi/dark/large-text, details, amount entry, transfer and selected-account history were opened for inspection. A fresh reviewer identified four material presentation issues; corrections and recapture verdict are tracked in `V4_FINISH_REVIEW.md`. Capture checkpoints taken before those corrections are not byte-identical final goldens until recaptured.

Final recaptures include all five width files, empty/keyboard composer, major module destinations, Pocket history and Hindi/dark/large-text Settings/Home. Fresh reviewer scored all four corrections resolved (`ship` at that scope only). Installed launcher icon and cold-start splash were visually inspected and contain the supplied rupee-leaf identity (`32-launcher.png`, `33-splash.png`). Final width/density, font scale1.0, night mode off, airplane mode off and hardware-keyboard preference were restored to their prior values.

Bounded logcat scan found no matching FATAL EXCEPTION / E/flutter / SIGSEGV lines in the inspected window; see `verification/v4/native-error-scan.txt`. This is not long-duration crash proof.

Still unverified natively: complete credit-card statement/payment matrix; native loan setup/payment; category/label edit/archive matrix; notification permission/delivery/reboot/time-zone; biometric enrollment/failure/cancel and inactivity lifecycle; SAF export/import/password-backup/restore interruption; all reports/filters/menus; full manual TalkBack and whole-app target/contrast audit. Financial core and visible-form regressions do not replace those native gates.

Frame performance remains unmeasured; see `NATIVE_PERFORMANCE_V4.md`. Screen render success is not a 60 FPS measurement. Browser research was completed separately; there is no browser-native database/security equivalence claim and no optional React prototype.
