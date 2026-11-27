# UI/UX design system

Source of truth: `lib/app/design.dart`. Mode: task-focused Android finance application, not a marketing page.

## Tokens
- Primary #164C3B; deep #0F3A2B; accent #DDF4A5.
- Light background #F7F8F5; surface white; ink #17231C.
- Dark background #101C17; surface #192820; elevated #23352B.
- Semantic income/expense/transfer/warning colors adapt via `PaisaroColors`.
- Spacing 4/8/12/16/20/24/32/40; screen horizontal inset 20.
- Radii 10/14/20/26; system-sized interactive controls intended to meet 48dp.
- Bundled Manrope with Noto Sans Devanagari fallback; no runtime downloads.
- Amounts use tabular figures, Indian grouping and integer-paise values.

## Components
`PaisaroMark`, `MoneyText`, `ScreenHeader`, `SectionHeader`, `Panel`, `CategoryGlyph`, `TransactionTile`, `AccountCardView`, `EmptyState`, `StatusPill`, `QuickAction`, `FullScreenMessage`, `showPaisaroSheet`.

`flows.dart`: transaction composer, account composer/manager, transaction details, filters. Keyboard-aware scrollable contents and persistent save actions. Native date/time pickers retain platform behavior.

## Behavior
Five-slot navigation: Home / Transactions / Add / Accounts / More. Back returns to Home before exiting. Selected-account history is explicitly scoped; bank history includes linked instruments through ledger entries. Hidden amounts must not leak through visible summaries. Actions have localized labels/tooltips. Status combines wording/icons with color.

## Adaptation
Text truncates only in summaries; details retain full notes/account names. Account card height grows with text scale. Shared components use bounded flexible amount columns and wrap status content. Donut layout switches from horizontal to stacked at narrow widths. Motion durations 140/220/380ms and authored motion disabled by system preference.

## Verification limits
Automated layout tests are not a substitute for a screen-reader audit or contrast measurements on every element. See `QA_TEST_PLAN.md` and `TEST_REPORT.md` for actual evidence.
