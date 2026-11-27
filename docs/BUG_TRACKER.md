# V4 bug tracker

V3 snapshot retained in `archive/v3/BUG_TRACKER.md`. No application code was changed before the V4 audit summary was presented.

| ID | Priority | Finding | V4 disposition |
|---|---|---|---|
| V4-01 | P1 | Navigation labels 9.5sp; no glass/fallback | New floating clipped glass bar, 11sp adaptive labels, opaque/reduced-motion/high-contrast fallback |
| V4-02 | P1 | Dropdown composer diverges from supplied reference | Centered INR, account/category/destination chips, all-options chooser, multiline note, live required-field gating, contextual save |
| V4-03 | P1 | Account summaries count transfers as income/expense | Restrict ordinary totals to income/expense kinds; retain complete history |
| V4-04 | P1 | Incoming transfer via linked UPI displayed negative on parent bank | Resolve destination's parent bank before applying account-perspective sign |
| V4-05 | P1 | Details actions not in overflow | Accessible menu separated from amount; three actions; delete confirmation retained |
| V4-06 | P2 | Category lists use bank glyphs; custom choices inconsistent | Category outline resolver shared by lists, composer, transaction rows/details; respect stored custom icon/color |
| V4-07 | P2 | Small status text fails contrast on tinted fills | Adaptive status foreground; measured warning/income/glass variants, pending final matrix |
| V4-08 | P2 | Default light warning 3.64:1; income/background 4.498:1 | Text roles adjusted to #895B16 / #158149; brand swatches retained separately |
| V4-09 | P2 | Crowded/low-hierarchy secondary metrics/empty states | Stacking FinancialMetric, module-specific guidance, reminder preference/history hierarchy |
| V4-10 | P2 | Every account dot rendered for arbitrarily many accounts | Limit indicators to selected page +/-3; keep page snapping/selection |
| V4-11 | QA | New glass labels overflow at large text | Reproduced in matrix, expanded bar height instead of shrinking text; final rerun pending |
| V4-12 | Release | Signing, permission/delivery/biometric matrix not complete | Explicit blockers/unverified tasks; do not label test builds production-ready |
| V4-13 | P1 | Lending, loan and category/label saves returned Futures from setState; Data Health rerun had the same issue | Replaced expression callbacks with synchronous assignment blocks; visible-form create/repayment/payment/rerun regressions pass in focused tests |
| V4-14 | P1 | Credit utilization incorrectly capped its numeric value at 100% | Show actual ratio, cap only progress fill; 150% credit-manager layout regression passes at 320dp/2x in both languages |
| V4-15 | P2 | Duplicating a transaction exposed its archived category as an available new choice | Archived-category exception now applies only to editing an existing record |
| V4-16 | P1 | Explicit navigation semantics excluded child tap actions without supplying an equivalent action | Added semantic onTap for all four destinations and central Add; regression asserts tap action |
| V4-17 | QA | Native profile retry installed but did not complete within 900 seconds | No valid frame report produced; FPS remains Unverified. Serial release builds avoid concurrent generated plugin registration changes |
| V4-18 | P2 | Native compact Transactions label broke within a word | Weighted widths, unchanged11sp, actual bundled-font line test and five final native widths; fresh reviewer resolved |
| V4-19 | P2 | Dark Settings system-bar foregrounds lacked contrast | Explicit theme-derived foregrounds on AppBar/global overlay; final native dark/large Hindi capture scored resolved |
| V4-20 | P2 | 412dp chart legend truncated ordinary category | Delayed horizontal breakpoint and wrapping legend; final 412/480 captures scored resolved |
| V4-21 | P2 | Empty amount hint remained14sp despite40sp entered amount | Explicit40sp hint; automated assertion/native capture scored resolved |
| V4-22 | Release | Stale development plugin registrant broke `--no-pub` release builds | Standard `flutter build ... --release` regenerated release registration; final APK/AAB passed without generated-source edits |

## Historical V3 repairs

| ID | Priority | Issue | State / evidence |
|---|---|---|---|
| B01 | P0 | Stale APK missing AOT library crashes | V2 clean rebuild repaired; recheck V3 archive |
| B02 | P1 | Flutter launcher icon | Supplied-logo resources packaged; emulator launcher and splash visually confirmed |
| B03 | P1 | Details layout/actions | Replaced with sheet; create/delete/cancel UI regression passes |
| B04 | P1 | Missing selected-account history | Wired existing account-scoped query; dedicated UI and filter shortcut |
| B05 | P1 | Narrow/large-text overflow | Primary 60-case matrix through 2x, secondary 8-case and keyboard 8-case matrices pass |
| B06 | P1 | Account carousel weak selection/hierarchy | Cards, type chips, indicators and selected summary implemented |
| B07 | P1 | Stale async selected-account results | Guard selected ID before committing results |
| B08 | P2 | Hard-coded dark-mode semantic colors | Reports, success states and loading surface corrected |
| B09 | P2 | UTF-8 double encoding from bulk edit | Safely repaired affected files; localization parity and UI test pass |
| B10 | P2 | Invalid persisted theme blocks app | System fallback implemented |
| B11 | P2 | Account history count mislabelled as monthly | Replaced with actual monthly net flow |
| B12 | Release | Production keystore absent | BLOCKED: debug signing only |
| B13 | QA | Full native permission/background/accessibility matrix | OPEN: do not equate widget tests with native verification |
| B14 | P1 | Linked instrument income counted as outflow in new summary | Use signed parent-bank entries, restricted to the instrument's events; regression added |
| B15 | P1 | Transfer composer omitted selected labels on save | Pass tags to atomic ledger post, same as income/expense |
| B16 | P1 | Settings visibility/default state stale after save | Local state refresh; repeated visibility toggle UI regression passes |
