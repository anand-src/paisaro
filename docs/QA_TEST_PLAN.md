# QA plan

## Automated
- Run `flutter analyze` and `flutter test`.
- Preserve money precision, transfers, account links, credit behavior, migrations, backup integrity, CSV validation, lending reversal, EMI and data-health tests.
- `screens_test.dart`: first account, amount privacy, expense form, details, cancel/confirm delete, navigation, Hindi settings.
- `responsive_test.dart`: 320/360/390/412/480 widths × English/Hindi × light/dark at 1x/1.5x/2x; long account names and nonempty ledger.
- `sheet_layout_test.dart`: keyboard-inset layout at 2x on 320/480, both languages/themes.
- `secondary_screens_test.dart`: 320/480 × English/Hindi × light/dark at 1.5x; budgets, lending, loans, categories/labels, reports, reminders, backup, CSV, data health, settings.
- `performance_test.dart`: disposable 1k/10k/50k datasets; warm 10-sample median/max for history/account/search/spending. No FPS inference.

## Native Android
Inspect emulator and CPH2531 independently. Verify install/update without data loss, offline launch, branding/splash, gestures, account-specific history, transaction composition/details, keyboard/safe areas, dark/Hindi and text scale. Capture screenshots with explicit device IDs. Baseline uses disposable emulator only; never clear the real phone.

Separately test notification permission denied/granted, scheduled delivery, reboot/time-zone behavior, biometric enrollment/failure/cancel, PIN lock/background, file picker/share, encrypted restore interruption and erase confirmation on disposable data.

## Accessibility
TalkBack reading/focus order, logical labels, duplicate announcements, hidden-amount privacy, touch-target audit, 2x text, contrast and reduced motion. Widget overflow tests prove layout only, not these audits.

## Release
Inspect APK/AAB: valid `libapp.so`, correct launcher resources, no INTERNET permission, package/version/min/target SDK, certificate identity and artifact SHA-256. Debug signing must be disclosed. Browser is supplementary only: this project uses native SQLite/plugins and no supported web target has been established.
