# V4 independent native finish review

Scope: code-led Flutter Android phone implementation against the user-pinned V4 direction. Actual installed release-emulator captures at 320/360/390/412/480 logical widths, real keyboard, details/menu, transfer, selected-account history, Hindi/dark/large text and a major-module contact sheet. No HTML/CSS detector applies to native Flutter.

Fresh reviewer disposition: **fix**.

Material findings:
1. English Transactions navigation label fragments at compact widths.
2. Dark Settings status/gesture bar foreground has incorrect contrast.
3. Chart switches to horizontal legend too early and truncates Food & Dining at 412dp.
4. Empty 0.00 amount hint does not match the entered 40sp amount hierarchy.

Correction batch: weighted tab allocation without shrinking labels; theme-derived app-bar and global system-bar styles; delayed horizontal-chart breakpoint with wrapping legend; explicit 40sp amount hint. Regression assertions added for normal-scale navigation word integrity, amount-hint size and both theme system-bar foregrounds.

Reviewer preservation requirements: exact supplied identity; bundled typography and forest/lime scheme; bounded glass/opaque/safe-area behavior; large entered INR amount/chips/fixed save; structured details overflow; truthful phone-only and empty-state evidence.

Post-correction recapture and scored verdict: **ship, scoped to the four corrections**. The fresh reviewer reread the same five width captures, empty/keyboard composer, dark Hindi Settings/Home and Pocket history from the final installed APK. Navigation word breaking, system-bar contrast, 412dp category truncation and empty-amount hierarchy were each scored **resolved**; no correction regressions observed. This does not certify all controls, native behavior or hardware performance.

The separate documenter created token-bearing root `DESIGN.md` and schemaVersion 2 `.impeccable/design.json`; both were checked after writing. No further application changes followed these final captures.
