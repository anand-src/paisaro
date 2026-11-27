# Application audit

## Existing implementation
Flutter/Riverpod/GoRouter UI; Drift/SQLite ledger schema v10; English/Hindi generated resources; integer-paise parsing and Indian rupee formatting. Existing tests cover money, transfers, linked instruments, migrations, budgets, lending, loans, backups, CSV, data health and PIN cryptography.

## Findings and dispositions
| Finding | Disposition |
|---|---|
| Default Flutter launcher branding | Supplied-logo legacy/adaptive/round/monochrome/splash resources added; final package inspection required |
| Details crowded in a generic dialog | Dedicated scrollable details sheet with metadata and explicit actions |
| Accounts did not surface account-specific history | Existing `history(account:)` wired into selected-account UI |
| Monolithic screen/flow code | Shared components in `design.dart`, public sheets in `flows.dart` |
| Weak balance/action hierarchy | New Home, account cards, grouped More navigation |
| Dark-mode hard-coded semantic colors | Theme extension and brightness-aware report/status colors |
| Narrow/large-text overflow | Reproduced in automated tests; primary matrix and secondary extremes repaired |
| Repeated account-selection queries can race | Ignore stale selected-account history results |
| Invalid saved theme can block loading | Fall back to system theme |
| Signing uses debug credentials | Unchanged and explicitly a release blocker |

## Data safeguards
No schema migration or production-data reset made for V3. Ledger logic and integer money retained. Destructive fixtures and bulk benchmark records run in memory; baseline capture uses a disposable emulator. Physical device data must not be cleared.

## Remaining audit limits
No original Paisaro recording was supplied. Comprehensive screen-reader, notification delivery, OEM launcher-mask, background scheduling, restore interruption and real-device performance matrices remain distinct verification tasks. App lock hides UI; it does not encrypt the SQLite database.
