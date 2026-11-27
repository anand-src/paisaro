# Accounts and Home update — implementation contract

## Inspected inputs and scope
Reviewed existing Flutter shell, account composer/manager/card, history filters, v10 SQLite schema, signed-entry ledger, backup/restore and regression tests. Reviewed both supplied images directly: layered monochromatic frosted icons and date-grouped transactions with All/Income/Expense controls. No additional account-card/form image was attached to this message; the existing Paisaro card is being expanded rather than copying an unseen reference.

The prior V4 screenshots are the initial baseline (`screenshots/before/accounts-update/`, copied from verified V4 captures). The emulator was disconnected at first, then restarted and the retained V4 APK installed. Additional live V4 Home/Accounts captures were taken on the disposable emulator: the observed account has ₹400 balance and ₹500 income/₹100 expense history. This supplies a native pre-upgrade checkpoint; no physical-phone financial screenshot was taken. Existing V4 APK/AAB and evidence remain separate.

## Direction
Keep the established forest/lime identity, local Manrope/Devanagari and light/dark themes. Home has a clean balance panel with optional hide/reveal and two separate compact cash-flow cards. No Net element. Accounts retain a swipe carousel, add holder/last-four identity, primary/accent choices and linked/history detail. Glass material is expressed by layered native vector components with sharp recognizable glyphs; no runtime icon requests, SVG parsing dependency or full-screen/per-icon blur. Navigation uses bounded blur, high-opacity tint and opaque/reduced-motion fallback, now Home/Accounts/Reports/Search with central Add retained. Advanced modules remain available through More in the Home header.

## Financial/data decisions
- Active, included, independent asset accounts contribute to Home. Archived/excluded accounts, duplicated linked balances and credit limits do not. Transfers remain balance-neutral across eligible accounts and excluded from ordinary income/expense.
- Additive schema **10 → 11**: accounts holder, last_four, currency and accent. Existing IDs, events, entries, amounts and preferences remain unchanged. New optional fields default blank/INR/zero.
- Store only four digits, not full account/card numbers. No fake holder or number is supplied for older accounts. Currency selection honestly supports INR only; there is no exchange-rate data or implicit conversion.
- Savings is a distinct independent asset type. Existing Bank/Cash/Wallet/Debit/Credit/UPI remain supported. Parent linkage remains restricted to the established Debit/UPI → Bank model to preserve ledger ownership rules.
- Edit metadata/default/exclusion without rewriting opening entries or account type/parent. Opening amount, type and parent are immutable after creation; record a ledger transaction to adjust balances. Accounts with financial history cannot be deleted; archive/reactivate with confirmation instead. Empty accounts retain confirmed deletion.
- Backup accepts schema11; schema10 snapshots still restore with safe defaults. Older app versions cannot restore a newer schema11 snapshot.

## Verification gates
Migration preservation, old/new backup round trips, exact money, privacy validation, active totals, create/edit metadata, new navigation/filters, responsive/light/dark/Hindi and keyboard forms have automated regression coverage. Native checkpoints and final package checks are recorded in `ACCOUNTS_HOME_TEST_REPORT.md`. The existing production-signing and OS-level verification limitations do not disappear with a visual update.

## Automated progress
- Focused account/migration/navigation/history suite: 10 passing cases, including schema10→11 preservation, old/new snapshot restore, metadata privacy and real visible create/edit/color/exclusion controls.
- Layout suite: 70 passing cases covering all requested widths, English/Hindi, light/dark, text scaling, keyboard-inset forms and150% credit utilization. Found and repaired card height and form-choice overflow instead of reducing fonts.
- Legacy migration fixtures now remove the new identity columns before simulating old schemas; the actual v10 migration is separately tested against populated records/preferences.
- New whole-app navigation test verifies Home's eligible balance, Accounts/Edit details, Reports, Search/All/Income/Expense, and More access. The previous Net-summary assertion was intentionally replaced because this UI element is now removed.
- Full regression/release rebuild remains a separate final gate; passing subsets are not advertised as a final full-suite result.

## Screenshot-led finish
- Manage account is a focused details/archive/history surface. Metadata editing goes through one shared editor rather than a second inconsistent inline editor.
- Last-four and INR-only helper copy wraps; full privacy/unsupported-conversion guidance remains readable.
- Account-icon choices use the shared glass vector component with explicit selected border and selected semantics.
- Transaction rows use date group headers rather than repeating dates beside every account; amount and description retain distinct bounded columns.
- Native archive/reactivate evidence: total ₹1,400 → ₹1,000 → ₹1,400, with original ₹500/₹100 history retained. New Savings page has real emulator-only ₹1,000 opening ledger and zero ordinary income/expense.
- Mechanical design detector returned `[]`; it is not a rendered contrast or native performance certification.
- Native post-update evidence is under `screenshots/after/accounts-update/`; early numbered captures are checkpoints. Final source also applies red expense text in selected-account summaries and the shared glass icons to account/filter/manage/More actions.
