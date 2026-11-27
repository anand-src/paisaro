# Paisaro V4 — design contract

Mode: Operate. Direction pinned by the supplied V4 PRD and transaction screenshot; `seed: none (pinned)`. Preserve the official rupee-and-leaf logo and local finance architecture. No new visual-world lottery or generated logo is needed.

## Direction contract
**Thesis:** Make recording and reviewing money fast and trustworthy; no promotional dashboard, miniature labels or ornamental nested cards.

**Own-world:** Forest green and tinted neutral surfaces, lime reserved for selection/action, Manrope/Noto Sans Devanagari bundled locally, consistent outline glyphs. Solid readable content surfaces; translucency only in the floating navigation.

**Story:** See eligible balance and monthly activity, inspect scoped history, add an exact-paise record with a visible account/category choice, and receive success only after an atomic commit.

**First viewport:** Small mark/actions, balance-first content, compact shortcuts. Composer: close/title, three-way selector, centered 40sp INR amount, wrapping account/category choices, clear detail groups; fixed 56dp context-aware save above the keyboard. Navigation floats within 12dp margins at 28dp radius, 20-sigma clipped blur, high-opacity tint, 54dp Add and normal-sized labels.

**Form:** Expand the incumbent Paisaro system using the user's specified layout and tokens, not a competitor clone. Android Back, safe areas, native pickers and local privacy remain intact.

**Finish:** unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance.

## Tokens
Light: background #F7F8F5, surface #FFFFFF, secondary #EFF2EE, primary #164C3B, accent #DDF4A5, ink #17231C, secondary ink #65736A, border #E1E7E1. Income #16834A, expense #C53D43, transfer #3268B5, warning #B7791F.

Dark: background #101C17, surface #192820, elevated #23352B, accent #DDF4A5, ink #F5F8F4, secondary ink #A7BBB0, border #304238. Income #87D7A0, expense #F3A8A8, transfer #9ABEFF, warning #F4CA79. Measure actual foreground/background pairs; warning tints are not automatically valid small-text colors.

Spacing 4/8/12/16/20/24/32/40. Screen inset 20dp; major sections 24dp; card padding 16dp; radii 16–24dp. Primary buttons 56dp; targets >=48dp. Headings 24–28sp; sections 18–20sp; body 14–16sp; secondary 12–14sp; navigation 11sp. Scale layout instead of shrinking every label. Money uses tabular figures and Indian grouping, never floating-point storage.

## Glass and motion
Blur only inside a clipped nav boundary. Layer an 88–94% opaque theme tint under text so changing content cannot destroy contrast. Respect disable-animations/accessibility preferences; persist an opaque-navigation option for low-end devices. No full-screen blur. Preserve tab/scroll state; body bottom padding clears the floating bar. Do not advertise a performance target as measured FPS.

Selection 200ms, fast feedback 150ms, sheet 280ms, chart 380ms; no artificial delays. RepaintBoundaries isolate expensive content. System reduced motion disables authored transitions and uses opaque navigation.

Measured implementation adjustment: retain the supplied brand swatches, but use #158149 for light income text and #895B16 for light warning text. The original income missed 4.5:1 on the light background and warning failed on white. Status foregrounds are adjusted separately against their tinted fills. Glass uses 92% surface tint in light mode and 94% in dark mode; tests include worst-case content underneath. The opaque fallback is user-controlled or accessibility-triggered, not an automatic measured-frame-rate detector.

## Reference decisions
- Supplied transaction screenshot: adopt amount-first input and contextual choices; omit PKR and competitor bank marks.
- Supplied Wise/N26/Revolut/Monzo/Wallet/Copilot screenshots: clear number hierarchy, contextual history and structured confirmation, not their promotional modules.
- Browser research: `https://mobbin.com/`, `https://pageflows.com/`, `https://m3.material.io/`, `https://developer.android.com/design/ui/mobile`, `https://docs.flutter.dev/ui`, `https://docs.flutter.dev/ui/animations`, `https://lucide.dev/icons/` opened/read with browser automation. Lucide supplies the consistent-outline reference; use the already bundled Material outline family rather than add runtime icon requests.
- Copilot production marketing UI was visually inspected at `https://www.copilot.money/`, including its actual budget-chart presentation. Wise public site and Apple OS overview were inspected. These public marketing examples do not imply authenticated app access.
- Monzo/Revolut Page Flows pages loaded after initial timeouts. Their flow annotations were inspected, but locked screens were not bypassed and full recordings are not claimed reviewed. Mobbin Finance+ requires a paid plan; supplied screenshots remain the direct production-screen evidence.

No reference screenshots ship as app assets. No separate React prototype is needed to modify the native architecture; browser research and native implementation/testing stay distinct.
