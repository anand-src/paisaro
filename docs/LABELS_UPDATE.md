# Labels reference-led update

## Delivered
- Home/Settings/More Labels entry points use the new reusable Labels page.
- This month / Overall scope, real per-label net totals and record counts; unused labels remain visible. List/grid switch, label creation and contextual information. No invented free-tier quota or `1/2` badge.
- Label details: name and scope, income-minus-expense total, total/income/expense transaction counts, proportional two-color bar, compact semantic income/expense cards, label-tagged history and Daily/Weekly/Monthly/Yearly grouping.
- Header Add opens the existing transaction composer with this label selected. Transaction taps open shared details and existing edit/duplicate/confirmed-delete actions. Label Edit changes name/color. Confirmed label deletion removes only label associations, preserving financial events, entries, balances and other tags.
- English/Hindi, theme-aware glass vector icons, light/dark, hidden amounts, loading/error/retry/empty states and paginated history. Edit occupies a reserved bottom action area instead of obscuring amounts.

## Financial and scope behavior
SQLite schema stays **11**; no migration is needed. Aggregates use integer paise and parameterized SQL. Transfers/principal appear in history/counts but never inflate ordinary income/expense. Each label reports its own tagged events; overlapping labels must not be summed into a global financial total. Deleting a label is a metadata operation, not financial deletion.

Scope is inherited from the Labels list: calendar month (half-open local start/end) or Overall. Period buttons **group loaded history**, not silently change the date scope. Weekly grouping starts Monday; monthly/yearly grouping uses local calendar boundaries. History loads 30 records at a time, with Load more. Summary totals cover the full scope; group subtotals cover the loaded records. A tooltip explains grouping/pagination. Sensitive amounts honor the existing hide preference.

The supplied references were reviewed directly. Paisaro retains its forest/lime theme, fonts and existing logo; the competitor's warm palette, icon assets, sample records and quota badge were not copied into production.

## Verification
- **162/162 tests pass**; `flutter analyze --no-pub`: no issues.
- New `test/labels_ui_test.dart`: 24 cases, including financial aggregation, unused labels, month scope, safe label deletion, calendar grouping, list/grid/scope/details controls, label editing/deletion confirmation, composer tag preselection and responsive layout/privacy at 320/360/390/412/480, English/Hindi, light/dark, 2× text.
- APK and AAB release builds succeed serially. APK has no INTERNET permission; APK/bundle signatures verified. Debug signing remains unchanged and is **not production signing**.
- Native API37 x86_64 emulator: create label, add ₹238 expense and ₹169 income from details with preselected tag; resulting net −₹69 and two records verified. List/grid, Monthly grouping, edit dialog, delete confirmation cancellation and transaction details inspected. Light/dark screenshots captured. The latest APK was installed as an update and launched; final screenshots `17`/`18` show the exact final APK.
- No fake data added to application seeds or the physical phone. Native sample data is disposable emulator-only. This labels update has **not been installed on the user's phone**.
- Before: `screenshots/before/labels-update/`. After: `screenshots/after/labels-update/`. Images `01`–`06` are development checkpoints; `08`–`16` show the refined implementation; `17`–`18` are final APK captures.
- Build/test/signature/manifest evidence: `verification/labels-update/`.

## Artifacts
| Artifact | Bytes | SHA-256 |
|---|---:|---|
| `dist/paisaro-labels-update-release.apk` | 69,957,789 | `BD8D98A3D3177EF8144AE7AC9DFB80A168D0F5DF520D35513FD679E8FEAE7FAA` |
| `dist/paisaro-labels-update-release.aab` | 67,891,694 | `0884FEBC162564AAC5DE38FFA1FAB8FF05080190EDEFF820468AEA395E6B5577` |

Remaining boundaries: physical-phone/OEM review, measured frame timing and complete manual TalkBack/contrast certification are not established by widget tests. Prior biometric/notification/file-recovery release gates remain open. No commit/push performed.
