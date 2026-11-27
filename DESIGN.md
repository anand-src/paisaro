---
name: Paisaro
description: "Your Money. Your Control. — restrained native finance in forest and lime"
colors:
  primary: "#164C3B"
  primary-deep: "#0F3A2B"
  accent: "#DDF4A5"
  background: "#F7F8F5"
  surface: "#FFFFFF"
  ink: "#17231C"
  muted: "#65736A"
  border: "#E1E7E1"
  input-fill: "#FBFCFA"
  chip-fill: "#F3F6F2"
  income: "#158149"
  expense: "#C53D43"
  transfer: "#3268B5"
  warning: "#895B16"
  dark-background: "#101C17"
  dark-surface: "#192820"
  dark-elevated: "#23352B"
  dark-ink: "#F5F8F4"
  dark-muted: "#A7BBB0"
  dark-border: "#304238"
  dark-income: "#87D7A0"
  dark-expense: "#F3A8A8"
  dark-transfer: "#9ABEFF"
  dark-warning: "#F4CA79"
  dark-chip-selected: "#354C3E"
  nav-inactive-light: "#526057"
typography:
  display-large:
    fontFamily: "Manrope, NotoSansDevanagari"
    fontSize: "40sp"
    fontWeight: 800
    lineHeight: 1.08
    letterSpacing: "-1.4sp"
  display-medium:
    fontFamily: "Manrope, NotoSansDevanagari"
    fontSize: "34sp"
    fontWeight: 800
    lineHeight: 1.1
    letterSpacing: "-1.1sp"
  display-small:
    fontFamily: "Manrope, NotoSansDevanagari"
    fontSize: "30sp"
    fontWeight: 800
    lineHeight: 1.12
    letterSpacing: "-0.9sp"
  headline-large:
    fontFamily: "Manrope, NotoSansDevanagari"
    fontSize: "28sp"
    fontWeight: 800
    lineHeight: 1.16
    letterSpacing: "-0.8sp"
  headline-medium:
    fontFamily: "Manrope, NotoSansDevanagari"
    fontSize: "27sp"
    fontWeight: 600
    lineHeight: 1.2
    letterSpacing: "-0.5sp"
  headline-small:
    fontFamily: "Manrope, NotoSansDevanagari"
    fontSize: "20sp"
    fontWeight: 700
    lineHeight: 1.24
    letterSpacing: "-0.3sp"
  title-large:
    fontFamily: "Manrope, NotoSansDevanagari"
    fontSize: "19sp"
    fontWeight: 600
    lineHeight: 1.28
    letterSpacing: "-0.2sp"
  title-medium:
    fontFamily: "Manrope, NotoSansDevanagari"
    fontSize: "16sp"
    fontWeight: 600
    lineHeight: 1.32
    letterSpacing: "-0.1sp"
  title-small:
    fontFamily: "Manrope, NotoSansDevanagari"
    fontSize: "14sp"
    fontWeight: 600
    lineHeight: 1.32
  body-large:
    fontFamily: "Manrope, NotoSansDevanagari"
    fontSize: "15sp"
    lineHeight: 1.45
  body-medium:
    fontFamily: "Manrope, NotoSansDevanagari"
    fontSize: "14sp"
    lineHeight: 1.45
  body-small:
    fontFamily: "Manrope, NotoSansDevanagari"
    fontSize: "12.5sp"
    lineHeight: 1.4
  label-large:
    fontFamily: "Manrope, NotoSansDevanagari"
    fontSize: "14sp"
    fontWeight: 700
    letterSpacing: "0.1sp"
  label-medium:
    fontFamily: "Manrope, NotoSansDevanagari"
    fontSize: "12sp"
    fontWeight: 600
    letterSpacing: "0.1sp"
  label-small:
    fontFamily: "Manrope, NotoSansDevanagari"
    fontSize: "11sp"
    fontWeight: 600
    letterSpacing: "0.5sp"
  amount:
    fontFamily: "Manrope, NotoSansDevanagari"
    fontSize: "40sp"
    fontWeight: 800
    letterSpacing: "-1sp"
  navigation:
    fontFamily: "Manrope, NotoSansDevanagari"
    fontSize: "11sp"
    fontWeight: 600
    lineHeight: 1.1
rounded:
  sm: "10dp"
  md: "14dp"
  lg: "20dp"
  xl: "26dp"
  account-card: "18dp"
  navigation: "28dp"
  add: "18dp"
spacing:
  gap4: "4dp"
  gap8: "8dp"
  gap12: "12dp"
  gap16: "16dp"
  gap20: "20dp"
  gap24: "24dp"
  gap32: "32dp"
  gap40: "40dp"
components:
  button-primary:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.surface}"
    rounded: "{rounded.md}"
    height: "56dp minimum"
  button-primary-dark:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.primary-deep}"
    rounded: "{rounded.md}"
    height: "56dp minimum"
  button-outlined:
    textColor: "{colors.ink}"
    rounded: "{rounded.md}"
    height: "56dp minimum"
  button-text:
    textColor: "{colors.primary}"
    rounded: "{rounded.sm}"
    size: "44dp minimum"
  input:
    backgroundColor: "{colors.input-fill}"
    textColor: "{colors.ink}"
    rounded: "{rounded.md}"
    padding: "16dp"
  input-amount:
    backgroundColor: "{colors.input-fill}"
    typography: "{typography.amount}"
    rounded: "{rounded.md}"
    padding: "16dp"
  chip:
    backgroundColor: "{colors.chip-fill}"
    textColor: "{colors.ink}"
    rounded: "{rounded.sm}"
    padding: "7dp 10dp"
  chip-selected:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.ink}"
    rounded: "{rounded.sm}"
    padding: "7dp 10dp"
  panel:
    backgroundColor: "{colors.surface}"
    rounded: "{rounded.lg}"
    padding: "16dp"
  navigation:
    rounded: "{rounded.navigation}"
    typography: "{typography.navigation}"
    height: "76dp base; grows with text scale"
  navigation-add:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.surface}"
    rounded: "{rounded.add}"
    size: "54dp"
---

# Design System: Paisaro

## Experience upgrade — 2026-11-27

This section supersedes earlier account-layout descriptions below. Preserve the
existing forest/lime light/dark tokens and 3:1 input outlines. The Accounts
PageView now includes every supported account type. Its compact card variant
places the balance at top right, followed by optional masked metadata, a real
daily closing-balance chart and current-month income/expense. Linked instruments
are explicitly marked **Shared bank balance** and never counted again in Total
Balance. Credit outstanding remains a liability, not available money.

Carousel selection uses 240ms scale/opacity, 260ms snapping, accessible 48dp
pagination targets and light haptics. Charts use a 400ms reveal. Tab changes use
a 220ms fade that preserves mounted tab state. All spatial motion honors Remove
animations; navigation retains its measured/low-RAM opaque fallback.

The first-run welcome uses bundled native vector drawing, a single finite
entrance, safe system-bar contrast and scroll-safe large text. It never runs for
an account-bearing upgrade or after completion. Search groups Income, Expense
and Net Balance in one responsive surface; the latter is filtered cash flow,
not available assets. Summary series and counts cover all matching records,
independently of pagination. See `docs/EXPERIENCE_UPGRADE_REPORT.md` for evidence,
financial boundaries and remaining limitations.

## Overview

**Confirmed direction: Forest/lime, premium, restrained native finance.** This is the user's pinned qualitative language, not a newly invented creative metaphor. The implemented world is code-led: solid readable surfaces, precise money hierarchy, contextual controls and a bounded floating navigation surface. Official existing rupee-and-leaf identity is retained.

Updated for the UI refinement/performance pass. `lib/app/design.dart`, `navigation.dart`, `transaction_row.dart`, `flows.dart` and `overview.dart` are implementation authority. Main shell page/section/primary-balance tokens are 27sp/600, 19sp/600 and 34sp/600; the composer amount remains 40sp/800. Compact native AppBars retain their existing sizing. `PRODUCT.md` supplies offline/data constraints. All lengths are Flutter logical dp or scalable sp. See `docs/UI_REFINEMENT_REPORT.md` for actual verification and remaining gates; older V4 captures and illustrative sidecar snippets are historical context, not current certification.

Existing V4 after-captures are pre-correction context only. This extraction is not final visual approval, a fresh rendered review, accessibility certification or app/release certification. Asset lineage is in `docs/ASSET_PROVENANCE_V4.md`; no generated production imagery was introduced.

Sidecar tonal ramps are synthesized panel-only visualization aids, not extracted or approved Flutter palette extensions. Its self-contained HTML/CSS snippets are illustrative translations only: CSS px stand in for dp/sp for display, native blur/shadow measurements are not CSS-equivalent, and browser hover/focus treatments do not specify production native state overlays. No production imagery, framework runtime or remote font loading is supplied by these snippets.

**Key Characteristics:**
- Forest identity and restrained lime selection/action.
- Solid content surfaces with bounded navigation glass only.
- Amount-first hierarchy, locally bundled bilingual typography and native affordances.
- Adaptive structure before label compression.

## Colors

The palette combines deep forest, warm green-tinted neutrals and pale lime with explicit financial semantics. Frontmatter records the extracted reusable core, not every category or editor swatch.

### Primary
- **Forest (`primary`)** carries light-theme primary controls and active navigation. **Deep forest (`primary-deep`)** carries the light hero and dark-theme on-primary text.
- **Lime (`accent`)** is selection/action emphasis, light selected chips and the dark primary action. It is not a general content-surface replacement.

### Neutral
- **Light canvas / white surface / green ink** separate the page, bounded groups and readable content. `muted` and `border` support metadata and grouping; `input-fill` and `chip-fill` are the actual light control fills.
- **Dark canvas / surface / elevated** provide tonal depth. Dark ink, muted and border are theme-specific; do not invert light colors mechanically. Dark selected chips use their own deeper green.
- Light inactive custom navigation uses `nav-inactive-light`, not the general muted token.

### Financial semantics and component palettes
- `income` and `warning` are the actual light semantic foregrounds used by `PaisaroColors`, adjusted from the supplied brand swatches. Original income (#16834A) and warning (#B7791F) remain in category/glyph definitions; they are not interchangeable with text semantics.
- Expense, transfer and all four dark status tokens are explicit. Transaction amounts are income-green, transfer-blue, and otherwise normal ink; expenses additionally carry a minus sign. Do not document every expense amount as red.
- `StatusPill` retains semantic tint/foreground roles. Category icons use the stored category icon/color through the shared palette and a single centered outline glyph. `GlassIcon` is a compatibility API name, not permission to add stacked backgrounds, per-icon shadows or gradients.
- Account cards use solid emerald (#103C2D), blue (#1B2F52), berry (#4A1F33), ochre (#4B3416), or violet (#2A2747), with white text and .72-alpha white metadata. The source's second palette entries do not make these cards gradients. Category and chart palettes remain local to their source functions; they do not replace financial semantic colors.

**The Semantic Foreground Rule.** Use theme semantic foregrounds for finance text; category swatches and tinted fills are not substitutes for verified text/background pairs.

## Typography

**Display and body:** bundled Manrope with bundled `NotoSansDevanagari` fallback for Hindi, as registered in `pubspec.yaml`. No runtime font fetches. The heavy compact headings and tabular money are purposeful finance hierarchy, not promotional typography.

### Hierarchy
- Screen headers use 27sp/600 headline-medium; section titles use 19sp/600 title-large. Primary Home balance uses the dedicated 34sp/600 tabular token. Older display/composer roles remain separate.
- Titles span 14–18sp at 600/700. Body is actually 12.5/14/15sp, not an aspirational 16sp default. Label roles are 11/12/14sp; do not shrink them globally to fit.
- The composer amount **and its empty `0.00` hint** use the `amount` role (40sp, 800, -1sp tracking). The rupee prefix is 26sp/700. This is an explicit per-field override of the general 14sp hint theme.
- Custom navigation is 11sp, 1.1 line height, weight 500 inactive / 600 active, with plain 23dp glyphs and a subtle 16×2dp active line.
- `MoneyText` applies tabular figures to its supplied/inherited style. Account balances locally use 30sp/800; transaction amounts use 15.5sp/800. AppBar titles locally use 20sp/800/-0.3sp, rather than the headline-small weight.

**The Money Alignment Rule.** Render money through `MoneyText` where available; keep Indian grouping and signed amounts rather than using proportional digits as decoration.

## Layout

Use the observed eight-step spacing scale. Screen horizontal inset is `gap20`; `Panel` padding is `gap16`. `Brand.inset` is (20, 8, 20, 120) dp; adaptive body clearance is `128 + clamp(scale(11) - 11, 0, 22) × 6` dp. Keep content clear of the floating bar instead of relying on a fixed web viewport model.

- **Navigation:** SafeArea with minimum margins (12, 0, 12, 8) dp; base content height 76dp plus `clamp(scale(11) - 11, 0, 22) × 6`. Four destination flex weights by index are **10 / 17 / 12 / 10**, with a fixed **54dp** Add between destinations 1 and 2 and 2dp horizontal padding around Add. Destination labels allow two lines, or three when scaled 11sp exceeds 15sp. These weighted slots are the current correction, not five equal columns.
- **Composer:** keyboard-inset padding, SafeArea, maximum height `screen height - keyboard inset - 24dp`, scrollable detail content and a separate fixed minimum-56dp save action. Account/category chips wrap at 8dp gaps, show four/eight initial options plus any selected off-list option, and offer View all when needed. Native date/time pickers remain native.
- **Spending overview:** horizontal donut/legend only when **inner LayoutBuilder width ≥400dp AND scaled 14sp ≤16sp**; otherwise stack vertically. This is not a device-width breakpoint. Donut is 158dp wide-layout / 148dp stacked, with a real top-five legend and remainder count. No-data state replaces the chart.
- **FinancialMetric:** stack when local width <300dp or scaled 14sp >18sp. Shared responsive grid helper uses `max(2, floor(width / min))`, with default `min=106dp`.
- **Sheets:** maximum width 640dp, safe areas and keyboard-aware scrolling; rounded upper corners and native drag handle. Icon-button minimum is 48dp; filled/outlined controls have a 48dp minimum width and 56dp minimum height. The existing text-button theme is 44×44dp: this extraction does not claim every current target is ≥48dp.
- **System chrome:** global navigator wrapper, main shell and AppBar theme derive system-bar icon foreground from brightness. Bars are transparent, navigation contrast enforcement is false, and light/dark icons track theme; do not infer a fixed status-bar foreground from one capture.

## Elevation & Depth

Content is primarily flat: `Panel` and themed cards use borders and tonal layering with zero card elevation; AppBars have zero rest/scrolled-under elevation. No full-screen blur. Account cards are solid-color surfaces without ornamental gradients.

### Shadow Vocabulary
- **Floating navigation:** Flutter `BoxShadow`, black alpha .07 light / .18 dark, blurRadius 8dp, offset (0, 3) dp.
- **Selected kind segment:** black alpha .06, blurRadius 6dp, offset (0, 2) dp.
- **Bounded glass:** 28dp clip, sigmaX/Y 8, surface alpha .92 light / .94 dark. Persisted opaque preference, reduced motion, high contrast and Android low-RAM capability bypass blur. A local raster-timing policy also switches only the bar to opaque once a 30-frame window has at least six raster-budget misses, after 20 warm-up frames; it does not oscillate or persist telemetry. The Scaffold reserves navigation height (`extendBody: false`); scroll padding is 24dp, not an oversized overlay spacer.

Motion uses `Brand.fast` 150ms, `normal` 220ms and `slow` 380ms. Navigation selection uses immediate stable alignment without an animated icon capsule. Shared sheet entry is 280ms and reverse is 220ms. Chart uses 380ms easeOutCubic. `Brand.motion` returns zero for disableAnimations.

**The Bounded Glass Rule.** Translucency belongs only inside the clipped navigation boundary, behind a high-opacity theme tint and with an opaque alternative.

## Shapes

Shared radius scale: sm/md/lg/xl 10/14/20/26dp. Fields/buttons use md; chips sm; panels lg; dialogs/sheets xl. Bank/payment cards use 18dp, 16dp padding and approximately 1.586:1 proportions at normal text scale. Accessibility text increases height rather than clipping. Navigation uses 28dp; central Add is 48dp with 18dp radius. No destination icon capsules.

## Components

### Buttons
Confident, restrained native actions. Filled buttons use theme primary/on-primary, becoming lime/deep-forest in dark mode. Minimum height and radius are in frontmatter; label is 15sp/700 with .1sp tracking. Disabled uses border/muted. Outlined buttons use on-surface text, border stroke and 14sp/700; text buttons use primary and 14sp/700. Flutter Material states, Ink feedback and keyboard focus remain framework-native; no custom web hover behavior is prescribed.

### Inputs / Fields
Filled, bordered and calm. Theme labels/hints are 14sp; content padding is 16dp. Focus changes border to theme primary at 1.6dp, error uses theme error. Dark fill is dark-elevated. Composer amount overrides hint and entry size together. Busy state disables editing; validation guidance stays visible and contextual save stays disabled until valid. Save shows progress, awaits ledger posting, and only returns success afterward.

### Chips and kind selector
Chips have a border, 12.5sp/600 labels, sm radius and 10dp horizontal / 7dp vertical padding; selected is lime in light and dark-chip-selected in dark. The theme hides the checkmark. Choice labels wrap up to two lines and retain tooltips. The three-way `KindSelector` is a different component: md outer boundary, 4dp inset, equal segments with 48dp minimum height, 10dp segment radius, 12sp/700 semantic-colored selected label/icon, and a small selected-only shadow. Its transition is 150ms.

### Cards / Containers
`Panel` remains available for actual grouped forms/metrics, not individual transaction cards. `AccountCardView` is a solid-color banking surface with white foreground, optional holder/last-four row and a semibold balance. Hide absent optional fields. No offline footer or placeholder identity. Credit outstanding/available credit remain distinct. Linked instruments are compact account rows without repeating their parent's balance.

### Navigation
`GlassNavigation` retains weighted destinations and scalable 68dp base height, plain glyphs, active underline and 48dp Add. Selection semantics/tooltips stay exposed. No content is laid out beneath the navigation bar. The opaque preference is persisted; measured raster fallback is session-local.

### Ledger rows, money and status
`TransactionRow` is shared by Home, Search, Transactions and selected-account history: 40dp glyph, 15sp/600 name, 12sp category/account/date, optional label line and 16sp/600 signed tabular amount. Income is green; expenses neutral with minus; transfers blue with account-perspective signs where applicable. Large values/scaled text stack before colliding. `TransactionTile` remains a compatibility component for other advanced modules, not the shell's primary row.

### Chart and empty states
`SpendingOverview` is a ledger-derived monthly donut with native previous/next controls, real legend values/percentages, category drill-in, hidden-money handling and a meaningful no-data state. It does not estimate data. `EmptyState` uses a 54dp bordered circular icon holder, 15sp/700 title, 12.5sp supporting copy and optional action; it uses bundled icons, not generated illustrations. Official `PaisaroMark` uses `assets/brand/logo.png` with BoxFit.contain and proportionate clipping; do not redraw it.

## Do's and Don'ts

### Do:
- **Do** preserve the pinned forest/lime, premium, restrained native finance direction and official existing logo.
- **Do** use actual theme tokens, tabular money, native controls and bundled bilingual fonts.
- **Do** adapt structure for local width, text scaling, safe areas and the keyboard before compressing labels.
- **Do** keep navigation blur clipped, heavily tinted and replaceable by the persisted opaque option.
- **Do** distinguish source extraction and pre-correction captures from final rendered approval.

### Don't:
- **Don't** substitute aspirational PRD values for the implemented radius, body type, motion or navigation values.
- **Don't** add promotional modules, ornamental nested cards, full-screen blur or decorative account gradients.
- **Don't** use category swatches as semantic text colors or color alone as the financial signifier.
- **Don't** replace the supplied identity, add runtime font/image requests or ship research screenshots/generated imagery.
- **Don't** treat sidecar HTML/CSS as a web prototype, production Flutter implementation or evidence of final app certification.
