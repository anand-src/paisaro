# Search and Transactions update

## Reference and scope
Reviewed the attached reference directly. Adopted compact typography, neutral surfaces, two cash-flow cards and small genuine trend lines. No greeting, balance hero, promotional banner, sample merchant records, dollar currency or photograph is used on Search. Existing Paisaro fonts, forest/lime identity and glass/opaque navigation remain. Home, Accounts, Labels and advanced-module designs are not replaced.

The existing navigation has Home/Accounts/Reports/Search rather than a separate Transactions destination. Search is now its own discovery surface; View all opens the full Transactions screen with the same query, period, account/category/label/type filters. Home/Accounts history links still open full Transactions. Its back arrow returns to Search; the existing bottom navigation remains available.

## Implementation
- `lib/app/search_discovery.dart`: rounded search field first, search clear/filter actions, Overview with current month/previous month/current week/custom date range, compact Income/Expenses cards with actual daily trends, recent matching transactions and View all. No separate redundant page title above the search field.
- `lib/app/transaction_row.dart`: shared Search/Transactions component. 40dp category glyph; note/name (falling back to actual category when no name was recorded); muted category/account; optional real custom labels; right-aligned tabular INR amount and date. Income is green with +, expense is neutral foreground with −, transfers retain blue. No bulky per-transaction cards. Large values/text stack before colliding; accessible labels retain full content.
- Full Transactions preserves All/Income/Expense controls, advanced filter sheet, query/date/tag/account/category filters, day grouping, clear, pagination and shared details/edit/duplicate/confirmed deletion. It now uses 16dp row padding and the compact component.
- `Ledger._historyWhere` shares parameterized search predicates between history and cash-flow aggregation. Search matches recorded note/name, account, destination account, category, label text and exact parsed INR amount (including comma/₹ formatting). History also returns actual label names without multiplying joined amounts.
- `Ledger.cashFlowDays`: income/expense-only aggregates for the full matching scope, independent of the 10-record recent preview or 30-record full-history page. Transfers, opening entries and principal movements do not enter ordinary income/expense totals. No schema change: version **11** remains.
- Daily local-calendar values include zero-activity dates. Long custom ranges are summed into at most 32 calendar bins. Trends are direct lines through those real values, not random/interpolated marketing graphs; a flat zero line represents no activity. Hidden amounts also hide the graphs.
- Filters and selected period affect both overview and results. Current week starts Monday; date ends are inclusive in the UI and converted to exclusive next-midnight boundaries for SQL. Local date bins and UTC calendar serials avoid DST day-length mistakes.
- Debounced 180ms search, pending/loading/error/retry/empty/no-match states; out-of-date FutureBuilder data is not presented as current while searching. Parent ledger refresh revisions reload the overview after record changes. Explicit Search focus ownership prevents the keyboard reopening after transaction details return.

## Verification
- **186/186 tests pass**; `flutter analyze --no-pub`: **No issues found**.
- `test/search_update_test.dart`: 24 tests. Covers actual totals, transfers/openings excluded, exact amount/category/account/note/label search, full-scope totals independent of pagination, calendar boundaries, zero-day/long-range chart bins, query clear/debounce, period/View all scope, add/delete refresh, keyboard focus, large amounts/long names, English/Hindi and light/dark at 320/360/390/412/480 with 2× text.
- Updated existing navigation and screen tests to distinguish Search discovery from View all Transactions; all financial/backup/labels regression tests still pass.
- API37 x86_64 emulator: inspected before/current screens, matching custom-label search, clear, View all, period choices, custom picker, details and light/dark layouts. Added a disposable ₹10 expense: overview ₹238 → ₹248; confirmed deletion restored ₹238. Income stayed ₹169. No sample data inserted into production seeds or the user's phone.
- Final APK installed as an emulator update, launched and visually inspected. `screenshots/after/search-update/13-final-search.png`, `14-final-focus-return.png`, `15-final-transactions.png` are exact final APK captures. Earlier captures record intermediate states and native action evidence. The final focus-return capture verifies the keyboard is closed after returning from details.
- Before evidence: `screenshots/before/search-update/01-search.png`. Logs, manifest, signatures, hashes and architecture lists: `verification/search-update/`.
- Mechanical detector returned `[]`; it does not certify rendered contrast, TalkBack or frame performance.

## Artifacts
| Artifact | Bytes | SHA-256 |
|---|---:|---|
| `dist/paisaro-search-update-release.apk` | 70,154,497 | `C0DF48DA919AE9FB3BA89FD2474D1934CAE5EF841A7D42B8AE7609FB5467A957` |
| `dist/paisaro-search-update-release.aab` | 67,997,100 | `CBD6D9757C7B8040B79171DAFDFCB1FD26E146D34403B525FE9686850178A1FE` |

Both release artifacts built serially and verified; each contains arm64/armv7/x86_64 AOT libraries. APK has no INTERNET permission. Android Debug signing remains in use: these are **test builds, not production-signed releases**. Self-signed bundle warnings do not establish Play acceptance.

Not installed on the physical phone for this request. Manual OEM/Hindi/large-text certification, complete TalkBack and rendered contrast audit, measured frame performance and the previously disclosed biometric/notification/file-recovery gates remain open. No commit/push performed.
