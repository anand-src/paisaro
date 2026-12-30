import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:flutter/services.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import '../l10n/app_localizations.dart';
import 'glass_icon.dart';
import 'group_appearance.dart';

/// Central design tokens for Paisaro.
///
/// Everything visual should come from here: colour, type, spacing, radii,
/// motion and the shared component library. Screens must not hard-code
/// styling that already exists as a token or component.
abstract final class Brand {
  // ---------------------------------------------------------------- palette
  static const primary = Color(0xFF4F46E5);
  static const primaryDeep = Color(0xFF4338CA);
  static const accent = Color(0xFF818CF8);
  static const selected = Color(0xFFEEF2FF);
  static const darkPrimary = Color(0xFFA5B4FC);
  static const background = Color(0xFFF5F6FA);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF0F172A);
  static const secondary = Color(0xFF64748B);
  static const border = Color(0xFFE2E8F0);
  static const controlOutline = Color(0xFF64748B);
  static const income = Color(0xFF16A34A);
  static const expense = Color(0xFFDC2626);
  static const transfer = Color(0xFF3268B5);
  static const warning = Color(0xFFD97706);

  // dark palette
  static const darkBackground = Color(0xFF0B1120);
  static const darkSurface = Color(0xFF151E2F);
  static const darkElevated = Color(0xFF1E293B);
  static const darkInk = Color(0xFFF8FAFC);
  static const darkSecondary = Color(0xFF94A3B8);
  static const darkBorder = Color(0xFF334155);
  static const darkControlOutline = Color(0xFF94A3B8);
  static const darkIncome = Color(0xFF4ADE80);
  static const darkExpense = Color(0xFFF87171);
  static const darkTransfer = Color(0xFF9ABEFF);
  static const darkWarning = Color(0xFFFBBF24);

  // ---------------------------------------------------------------- spacing
  static const gap4 = 4.0;
  static const gap8 = 8.0;
  static const gap12 = 12.0;
  static const gap16 = 16.0;
  static const gap20 = 20.0;
  static const gap24 = 24.0;
  static const gap32 = 32.0;
  static const gap40 = 40.0;
  static const screenX = 20.0;
  static const radiusSm = 10.0;
  static const radiusMd = 14.0;
  static const radiusLg = 20.0;
  static const radiusXl = 26.0;
  static const minTouch = 48.0;
  static const pageTitle = TextStyle(fontSize: 24, fontWeight: FontWeight.w700);
  static const sectionTitle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
  );
  static const balanceType = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.w700,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Money roles used across screens. Values match the existing rendering so
  /// introducing them does not change the visual identity.
  static const amountMetric = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const amountCard = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.4,
    height: 1.1,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const cardRadius = 18.0;
  static const categoryPalette = [
    primary,
    Color(0xFF345995),
    Color(0xFF7A3959),
    Color(0xFF785225),
    Color(0xFF46436D),
  ];

  /// The Scaffold reserves navigation height. Scroll bodies need only ordinary
  /// breathing room, not an oversized compensating spacer under an overlay.
  static const inset = EdgeInsets.fromLTRB(screenX, 8, screenX, 24);
  static double bottomClearance(BuildContext context) => gap24;

  // ----------------------------------------------------------------- motion
  static const fast = Duration(milliseconds: 150);
  static const normal = Duration(milliseconds: 220);
  static const slow = Duration(milliseconds: 380);

  static Duration motion(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;

  // ------------------------------------------------------------- semantics
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static SystemUiOverlayStyle systemBars(Brightness brightness) =>
      (brightness == Brightness.dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarContrastEnforced: false,
            statusBarIconBrightness: brightness == Brightness.dark
                ? Brightness.light
                : Brightness.dark,
            systemNavigationBarIconBrightness: brightness == Brightness.dark
                ? Brightness.light
                : Brightness.dark,
          );

  static PaisaroColors colors(BuildContext context) =>
      Theme.of(context).extension<PaisaroColors>()!;

  static Color incomeOf(BuildContext context) => colors(context).income;
  static Color expenseOf(BuildContext context) => colors(context).expense;
  static Color transferOf(BuildContext context) => colors(context).transfer;
  static Color warningOf(BuildContext context) => colors(context).warning;
  static Color statusForeground(Color color, Brightness brightness) =>
      brightness == Brightness.dark
      ? Color.lerp(color, Colors.white, .6)!
      : Color.lerp(color, ink, .18)!;

  static Color typeColor(BuildContext context, String kind) => switch (kind) {
    'income' => incomeOf(context),
    'expense' => expenseOf(context),
    'transfer' => transferOf(context),
    _ => colors(context).muted,
  };

  // ------------------------------------------------------------------ theme
  static ThemeData theme(
    Brightness brightness, {
    GlassSkin skin = GlassSkin.ruby,
  }) {
    final dark = brightness == Brightness.dark;
    final rubyLight = !dark && skin == GlassSkin.ruby;
    final cobaltLight = !dark && skin == GlassSkin.cobalt;
    final bg = dark
        ? darkBackground
        : rubyLight
        ? const Color(0xfff7e8ec)
        : cobaltLight
        ? const Color(0xffe8f0fc)
        : background;
    final surf = dark
        ? darkSurface
        : rubyLight
        ? const Color(0xfffbeff3)
        : cobaltLight
        ? const Color(0xfff2f7ff)
        : surface;
    final lightPrimary = rubyLight
        ? const Color(0xffc21833)
        : cobaltLight
        ? const Color(0xff3554d6)
        : primary;
    final lightSelected = rubyLight
        ? const Color(0xfffad0da)
        : cobaltLight
        ? const Color(0xffd9e6ff)
        : selected;
    final lightPrimaryDeep = rubyLight
        ? const Color(0xff9f122b)
        : cobaltLight
        ? const Color(0xff243c9e)
        : primaryDeep;
    final on = dark ? darkInk : ink;
    // The supplied #64748B is 4.41:1 on #F5F6FA. Use a near-identical
    // accessible foreground for body copy, retaining the supplied palette.
    // Slightly deeper than #627187 so body copy keeps >=4.5:1 on the
    // skin-tinted light canvas as well as on pure white.
    final muted = dark ? darkSecondary : const Color(0xFF526175);
    final line = dark
        ? darkBorder
        : rubyLight
        ? const Color(0xFFE3B7C3)
        : cobaltLight
        ? const Color(0xFFBFD2F0)
        : border;
    // Elevated Material surfaces follow the skin tint too; pure white here
    // made dialogs/cards/inputs wash the chosen theme out in light mode.
    final elevated = dark ? darkElevated : surf;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: dark ? darkPrimary : lightPrimary,
      onPrimary: dark ? darkBackground : Colors.white,
      primaryContainer: dark ? darkElevated : lightSelected,
      onPrimaryContainer: dark ? darkInk : lightPrimaryDeep,
      secondary: dark ? darkPrimary : lightPrimary,
      onSecondary: dark ? darkBackground : Colors.white,
      secondaryContainer: dark ? darkElevated : lightSelected,
      onSecondaryContainer: on,
      tertiary: transfer,
      onTertiary: Colors.white,
      error: dark ? darkExpense : const Color(0xFFC91E1E),
      onError: dark ? const Color(0xFF3A0A0C) : Colors.white,
      surface: surf,
      onSurface: on,
      surfaceContainerHighest: elevated,
      onSurfaceVariant: muted,
      outline: line,
      outlineVariant: dark ? darkBorder : border,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: on,
      onInverseSurface: surf,
      inversePrimary: dark ? accent : lightPrimary,
    );

    final text = _textTheme(on).apply(bodyColor: on, displayColor: on);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
      scaffoldBackgroundColor: dark ? Colors.transparent : bg,
      canvasColor: bg,
      fontFamily: 'Inter',
      fontFamilyFallback: const ['NotoSansDevanagari'],
      textTheme: text,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      splashFactory: InkSparkle.splashFactory,
      extensions: [
        PaisaroColors(
          income: dark ? darkIncome : const Color(0xFF127745),
          expense: dark ? darkExpense : const Color(0xFFC91E1E),
          transfer: dark ? darkTransfer : transfer,
          warning: dark ? darkWarning : const Color(0xFF895B16),
          muted: muted,
          border: line,
          surface: surf,
          elevated: elevated,
          hero: dark ? darkElevated : lightPrimaryDeep,
          onHero: Colors.white,
          accent: dark ? accent : lightPrimary,
        ),
      ],
      appBarTheme: AppBarTheme(
        systemOverlayStyle: systemBars(brightness),
        backgroundColor: dark ? Colors.transparent : bg,
        foregroundColor: on,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: 60,
        titleTextStyle: TextStyle(
          fontFamily: 'Inter',
          fontFamilyFallback: const ['NotoSansDevanagari'],
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: on,
        ),
      ),
      cardTheme: CardThemeData(
        color: surf,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: BorderSide(color: line),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 56),
          backgroundColor: dark ? darkPrimary : lightPrimary,
          foregroundColor: dark ? darkBackground : Colors.white,
          disabledBackgroundColor: line,
          disabledForegroundColor: muted,
          textStyle: const TextStyle(
            fontFamily: 'Inter',
            fontFamilyFallback: ['NotoSansDevanagari'],
            fontWeight: FontWeight.w600,
            fontSize: 15,
            letterSpacing: 0.1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 56),
          foregroundColor: on,
          side: BorderSide(color: line),
          textStyle: const TextStyle(
            fontFamily: 'Inter',
            fontFamilyFallback: ['NotoSansDevanagari'],
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: dark ? accent : lightPrimary,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(
            fontFamily: 'Inter',
            fontFamilyFallback: ['NotoSansDevanagari'],
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSm),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: on,
          minimumSize: const Size(minTouch, minTouch),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? darkElevated : surf,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        labelStyle: TextStyle(color: muted, fontSize: 14),
        floatingLabelStyle: TextStyle(color: dark ? accent : lightPrimary),
        hintStyle: TextStyle(color: muted, fontSize: 14),
        prefixIconColor: muted,
        suffixIconColor: muted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(
            color: dark ? darkControlOutline : controlOutline,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(
            color: dark ? darkControlOutline : controlOutline,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(
            color: dark ? accent : lightPrimary,
            width: 1.6,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: scheme.error),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: dark ? darkElevated : background,
        selectedColor: dark ? darkElevated : selected,
        disabledColor: line,
        side: BorderSide(color: line),
        labelStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: on,
        ),
        secondaryLabelStyle: TextStyle(color: on),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSm),
        ),
        showCheckmark: false,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: dark ? const Color(0xF20B0D17) : surf,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusXl),
          side: BorderSide(
            color: dark
                ? Colors.white.withValues(alpha: .14)
                : Colors.transparent,
          ),
        ),
        titleTextStyle: TextStyle(
          fontFamily: 'Inter',
          fontFamilyFallback: const ['NotoSansDevanagari'],
          fontSize: 22,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          color: on,
        ),
        contentTextStyle: TextStyle(
          fontFamily: 'Inter',
          fontFamilyFallback: const ['NotoSansDevanagari'],
          fontSize: 14.5,
          height: 1.45,
          color: muted,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: dark ? const Color(0xF20B0D17) : surf,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: dark ? const Color(0xF20B0D17) : surf,
        showDragHandle: true,
        dragHandleColor: line,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusXl)),
        ),
        constraints: const BoxConstraints(maxWidth: 640),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: dark ? const Color(0xF20B0D17) : surf,
        headerBackgroundColor: dark
            ? const Color(0x33101018)
            : lightPrimaryDeep,
        headerForegroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(23)),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: dark ? const Color(0xF20B0D17) : surf,
        dialBackgroundColor: dark ? const Color(0x22101018) : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(23)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: surf,
        surfaceTintColor: Colors.transparent,
        indicatorColor: dark ? darkElevated : lightSelected,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSm),
        ),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 23,
            color: states.contains(WidgetState.selected)
                ? (dark ? accent : lightPrimaryDeep)
                : muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: 'Inter',
            fontFamilyFallback: const ['NotoSansDevanagari'],
            fontSize: 11.5,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w800
                : FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? (dark ? accent : lightPrimaryDeep)
                : muted,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? const Color(0xF21A1420) : lightPrimaryDeep,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(dark ? 24 : radiusMd),
          side: BorderSide(
            color: dark
                ? Colors.white.withValues(alpha: .14)
                : Colors.transparent,
          ),
        ),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
      dividerTheme: DividerThemeData(color: line, thickness: 1, space: 1),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        iconColor: dark ? accent : lightPrimary,
        minVerticalPadding: 10,
        titleTextStyle: TextStyle(
          fontFamily: 'Inter',
          fontFamilyFallback: const ['NotoSansDevanagari'],
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: on,
        ),
        subtitleTextStyle: TextStyle(
          fontFamily: 'Inter',
          fontFamilyFallback: const ['NotoSansDevanagari'],
          fontSize: 12.5,
          color: muted,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: surf,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
        ),
        textStyle: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: on,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: dark ? accent : lightPrimary,
        linearTrackColor: line,
        circularTrackColor: line,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          textStyle: const WidgetStatePropertyAll(
            TextStyle(
              fontFamily: 'Inter',
              fontFamilyFallback: ['NotoSansDevanagari'],
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          side: WidgetStatePropertyAll(BorderSide(color: line)),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: dark ? darkElevated : lightPrimaryDeep,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontFamilyFallback: ['NotoSansDevanagari'],
          color: Colors.white,
          fontSize: 13,
        ),
      ),
    );
  }

  static TextTheme _textTheme(Color on) => TextTheme(
    displayLarge: const TextStyle(
      fontSize: 40,
      fontWeight: FontWeight.w800,
      letterSpacing: -1.4,
      height: 1.08,
    ),
    displayMedium: const TextStyle(
      fontSize: 34,
      fontWeight: FontWeight.w800,
      letterSpacing: -1.1,
      height: 1.1,
    ),
    displaySmall: const TextStyle(
      fontSize: 30,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.9,
      height: 1.12,
    ),
    headlineLarge: const TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.8,
      height: 1.16,
    ),
    headlineMedium: const TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.5,
      height: 1.2,
    ),
    headlineSmall: const TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.3,
      height: 1.24,
    ),
    titleLarge: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.2,
      height: 1.28,
    ),
    titleMedium: const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.1,
      height: 1.32,
    ),
    titleSmall: const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      height: 1.32,
    ),
    bodyLarge: const TextStyle(fontSize: 15, height: 1.45),
    bodyMedium: const TextStyle(fontSize: 14, height: 1.45),
    bodySmall: const TextStyle(fontSize: 13, height: 1.4),
    labelLarge: const TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
    ),
    labelMedium: const TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
    ),
    labelSmall: const TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.5,
    ),
  );
}

/// Semantic colours that change with brightness. Read with `Brand.colors`.
@immutable
class PaisaroColors extends ThemeExtension<PaisaroColors> {
  const PaisaroColors({
    required this.income,
    required this.expense,
    required this.transfer,
    required this.warning,
    required this.muted,
    required this.border,
    required this.surface,
    required this.elevated,
    required this.hero,
    required this.onHero,
    required this.accent,
  });

  final Color income;
  final Color expense;
  final Color transfer;
  final Color warning;
  final Color muted;
  final Color border;
  final Color surface;
  final Color elevated;
  final Color hero;
  final Color onHero;
  final Color accent;

  @override
  PaisaroColors copyWith({
    Color? income,
    Color? expense,
    Color? transfer,
    Color? warning,
    Color? muted,
    Color? border,
    Color? surface,
    Color? elevated,
    Color? hero,
    Color? onHero,
    Color? accent,
  }) => PaisaroColors(
    income: income ?? this.income,
    expense: expense ?? this.expense,
    transfer: transfer ?? this.transfer,
    warning: warning ?? this.warning,
    muted: muted ?? this.muted,
    border: border ?? this.border,
    surface: surface ?? this.surface,
    elevated: elevated ?? this.elevated,
    hero: hero ?? this.hero,
    onHero: onHero ?? this.onHero,
    accent: accent ?? this.accent,
  );

  @override
  PaisaroColors lerp(PaisaroColors? other, double t) {
    if (other == null) return this;
    return PaisaroColors(
      income: Color.lerp(income, other.income, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      transfer: Color.lerp(transfer, other.transfer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      border: Color.lerp(border, other.border, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      elevated: Color.lerp(elevated, other.elevated, t)!,
      hero: Color.lerp(hero, other.hero, t)!,
      onHero: Color.lerp(onHero, other.onHero, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
    );
  }
}

/// Money is always rendered with tabular figures so columns line up and
/// values do not jitter when they animate.
class MoneyText extends StatelessWidget {
  final String value;
  final TextStyle? style;
  final TextAlign? align;
  final int? maxLines;
  const MoneyText(
    this.value, {
    super.key,
    this.style,
    this.align,
    this.maxLines,
  });

  @override
  Widget build(BuildContext context) => Text(
    value,
    textAlign: align,
    maxLines: maxLines,
    overflow: maxLines == null ? null : TextOverflow.ellipsis,
    style: (style ?? DefaultTextStyle.of(context).style).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );
}

/// Reserves the actual previous layout without exposing stale values, actions
/// or semantics. The static bars avoid animation cost and honor reduced motion.
class AsyncContentPlaceholder extends StatelessWidget {
  const AsyncContentPlaceholder({
    super.key,
    required this.child,
    this.failed = false,
    required this.onRetry,
    this.semanticLabel,
  });
  final Widget child;
  final bool failed;
  final VoidCallback onRetry;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Stack(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(),
          child: Visibility(
            visible: false,
            maintainState: true,
            maintainAnimation: true,
            maintainSize: true,
            child: child,
          ),
        ),
        Positioned.fill(
          child: failed
              ? Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(s.failed),
                        OutlinedButton(
                          onPressed: onRetry,
                          child: Text(s.retry),
                        ),
                      ],
                    ),
                  ),
                )
              : Semantics(
                  label: semanticLabel ?? s.searchTransactions,
                  liveRegion: true,
                  child: ExcludeSemantics(
                    child: LayoutBuilder(
                      builder: (context, box) {
                        return Column(
                          children: [
                            const SizedBox(height: 8),
                            const LinearProgressIndicator(minHeight: 2),
                            Expanded(
                              child: ListView.builder(
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: (box.maxHeight / 80).ceil(),
                                itemBuilder: (_, index) => Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                    horizontal: 16,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      FractionallySizedBox(
                                        widthFactor: .65,
                                        child: Container(
                                          height: 14,
                                          color: Brand.colors(context).border,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      FractionallySizedBox(
                                        widthFactor: .4,
                                        child: Container(
                                          height: 10,
                                          color: Brand.colors(context).border,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

/// A readable metric that stacks before squeezing either its label or value.
class FinancialMetric extends StatelessWidget {
  const FinancialMetric({
    super.key,
    required this.label,
    required this.value,
    this.color,
  });
  final String label, value;
  final Color? color;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final heading = Text(
        label,
        style: TextStyle(fontSize: 13, color: Brand.colors(context).muted),
      );
      final number = MoneyText(
        value,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      );
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child:
            constraints.maxWidth < 300 ||
                MediaQuery.textScalerOf(context).scale(14) > 18
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [heading, const SizedBox(height: 3), number],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: heading),
                  const SizedBox(width: 12),
                  Flexible(child: number),
                ],
              ),
      );
    },
  );
}

/// The supplied Paisaro mark. Never redraw or replace it.
class PaisaroMark extends StatelessWidget {
  final double size;
  final bool wordmark;
  final Color? wordmarkColor;
  const PaisaroMark({
    super.key,
    this.size = 32,
    this.wordmark = false,
    this.wordmarkColor,
  });

  @override
  Widget build(BuildContext context) {
    final mark = ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.26),
      child: Image.asset(
        'assets/brand/logo.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        semanticLabel: 'Paisaro',
      ),
    );
    if (!wordmark) return mark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 10),
        Text(
          'Paisaro',
          style: TextStyle(
            fontSize: size * 0.62,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
            color: wordmarkColor,
          ),
        ),
      ],
    );
  }
}

/// Standard page heading used inside the four primary tabs.
class ScreenHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget? leading;
  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.leading,
  });

  @override
  Widget build(BuildContext context) {
    final c = Brand.colors(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Brand.screenX, 8, Brand.screenX, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: c.muted),
                  ),
                ],
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;
  const SectionHeader(
    this.title, {
    super.key,
    this.action,
    this.onAction,
    this.padding = const EdgeInsets.only(bottom: 10),
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        if (action != null)
          Flexible(
            child: TextButton(
              onPressed: onAction,
              child: Text(
                action!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
      ],
    ),
  );
}

/// A surface with the standard border + radius. Used sparingly, for real
/// grouping — not as decoration around every block.
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;
  final double radius;
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.onTap,
    this.radius = Brand.radiusLg,
  });

  @override
  Widget build(BuildContext context) {
    final c = Brand.colors(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final content = Padding(padding: padding, child: child);
    return Material(
      color: color ?? (dark ? const Color(0x66101524) : c.surface),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(dark ? 23 : radius),
        side: BorderSide(
          color: dark ? Colors.white.withValues(alpha: .14) : c.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}

/// Category glyph + tint used across home, transactions and details.
class CategoryStyle {
  final IconData icon;
  final Color tint;
  const CategoryStyle(this.icon, this.tint);
}

CategoryStyle categoryStyle(String name, ColorScheme scheme) => switch (name) {
  'Food & Dining' => CategoryStyle(
    Icons.restaurant_outlined,
    const Color(0xFFD9663D),
  ),
  'Transport' => CategoryStyle(
    Icons.directions_bus_outlined,
    const Color(0xFF3268B5),
  ),
  'Shopping' => CategoryStyle(
    Icons.shopping_bag_outlined,
    const Color(0xFF7A3959),
  ),
  'Groceries' => CategoryStyle(
    Icons.local_grocery_store_outlined,
    const Color(0xFF3E7C4F),
  ),
  'Rent' => CategoryStyle(Icons.home_work_outlined, const Color(0xFF785225)),
  'Bills & Utilities' => CategoryStyle(
    Icons.bolt_outlined,
    const Color(0xFFB7791F),
  ),
  'Education' => CategoryStyle(Icons.school_outlined, const Color(0xFF46436D)),
  'Health' => CategoryStyle(Icons.favorite_border, const Color(0xFFC53D43)),
  'Entertainment' => CategoryStyle(
    Icons.movie_outlined,
    const Color(0xFF8E4585),
  ),
  'Travel' => CategoryStyle(Icons.flight_outlined, const Color(0xFF2A7F8E)),
  'Subscriptions' => CategoryStyle(
    Icons.subscriptions_outlined,
    const Color(0xFF5B5FA8),
  ),
  'Loan Interest' => CategoryStyle(
    Icons.percent_rounded,
    const Color(0xFF9A5B00),
  ),
  'Salary' => CategoryStyle(
    Icons.account_balance_wallet_outlined,
    const Color(0xFF16834A),
  ),
  'Freelancing' => CategoryStyle(Icons.work_outline, const Color(0xFF2F7D62)),
  'Business' => CategoryStyle(
    Icons.business_center_outlined,
    const Color(0xFF565F2F),
  ),
  'Allowance' => CategoryStyle(
    Icons.card_giftcard_rounded,
    const Color(0xFF7C5C00),
  ),
  'Gifts' => CategoryStyle(Icons.redeem_rounded, const Color(0xFF9A4E6C)),
  'Interest' => CategoryStyle(
    Icons.trending_up_rounded,
    const Color(0xFF16834A),
  ),
  'Other Income' => CategoryStyle(
    Icons.add_circle_outline,
    const Color(0xFF2F7D62),
  ),
  'Other Expenses' => CategoryStyle(
    Icons.more_horiz_rounded,
    const Color(0xFF65736A),
  ),
  'Transfer' => CategoryStyle(Icons.swap_horiz_rounded, scheme.tertiary),
  _ => CategoryStyle(Icons.receipt_long_outlined, const Color(0xFF65736A)),
};

const categorySymbols = [
  Icons.category_outlined,
  Icons.restaurant_outlined,
  Icons.shopping_bag_outlined,
  Icons.directions_bus_outlined,
  Icons.home_outlined,
];

IconData categoryIconFor(String name, int index, ColorScheme scheme) =>
    index == 0
    ? categoryStyle(name, scheme).icon
    : categorySymbols[index.clamp(0, 4)];

class CategoryGlyph extends StatelessWidget {
  final String category;
  final double size;
  final IconData? iconOverride;
  final Color? tintOverride;
  final String? artwork;
  final int? symbol;
  const CategoryGlyph(
    this.category, {
    super.key,
    this.size = 40,
    this.iconOverride,
    this.tintOverride,
    this.artwork,
    this.symbol,
  });

  @override
  Widget build(BuildContext context) {
    final style = categoryStyle(category, Theme.of(context).colorScheme);
    final tint = tintOverride ?? style.tint;
    if (artwork != null || symbol != null) {
      return GroupGlyph(
        artwork: artwork,
        icon: symbol == null
            ? (iconOverride ?? style.icon)
            : labelIcons[symbol!.clamp(0, labelIcons.length - 1)],
        color: tint,
        size: size,
      );
    }
    return GlassIcon(iconOverride ?? style.icon, size: size, tint: tint);
  }
}

/// One transaction row. Title, account + date, and a prominent signed amount.
class TransactionTile extends StatelessWidget {
  final IconData? categoryIcon;
  final Color? categoryTint;
  final String title;
  final String subtitle;
  final String amount;
  final String kind;
  final String category;
  final String? typeLabel;
  final VoidCallback? onTap;
  final bool showDivider;
  final Widget? trailing;
  const TransactionTile({
    super.key,
    this.categoryIcon,
    this.categoryTint,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.kind,
    required this.category,
    this.typeLabel,
    this.onTap,
    this.showDivider = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final c = Brand.colors(context);
    final amountColor = switch (kind) {
      'income' => c.income,
      'expense' => c.expense,
      'transfer' => c.transfer,
      _ => Theme.of(context).colorScheme.onSurface,
    };
    final signed = amount.startsWith('₹') && amount != '••••'
        ? switch (kind) {
            'expense' => '−$amount',
            'income' => '+$amount',
            _ => amount,
          }
        : amount;
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          CategoryGlyph(
            category,
            iconOverride: categoryIcon,
            tintOverride: categoryTint,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: c.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            fit: FlexFit.loose,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * 0.46,
              ),
              child:
                  trailing ??
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      MoneyText(
                        signed,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                          color: amountColor,
                        ),
                      ),
                      if (typeLabel != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          typeLabel!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: c.muted),
                        ),
                      ],
                    ],
                  ),
            ),
          ),
        ],
      ),
    );
    return Semantics(
      button: onTap != null,
      label:
          '$title, $subtitle, $signed${typeLabel == null ? '' : ', $typeLabel'}',
      child: Column(
        children: [
          if (onTap == null)
            row
          else
            InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(Brand.radiusSm),
              child: row,
            ),
          if (showDivider) Divider(height: 1, indent: 52, color: c.border),
        ],
      ),
    );
  }
}

/// Premium account card used by the accounts carousel and account editor.
class AccountCardView extends StatelessWidget {
  static double heightFor(BuildContext context, {double? width}) =>
      (width ?? MediaQuery.sizeOf(context).width - 40) / 1.586 +
      (MediaQuery.textScalerOf(context).scale(16) - 16).clamp(0, 48) * 12;
  final String holder, lastFour;
  final int accent;
  final String name;
  final String typeLabel;
  final String balance;
  final int icon;
  final int color;
  final bool isCredit;
  final String? outstanding;
  final String? available;
  final Widget? history;
  final String? income, expense;
  final double? utilization;
  final bool archived;
  final bool preferred;
  final bool sharedBalance;
  final VoidCallback? onTap;

  /// Overrides the credit figure's label ("Outstanding balance" by default),
  /// e.g. "Credit balance" when a card has been overpaid.
  final String? outstandingLabel;

  const AccountCardView({
    super.key,
    required this.name,
    required this.typeLabel,
    required this.balance,
    required this.icon,
    required this.color,
    this.isCredit = false,
    this.outstanding,
    this.available,
    this.history,
    this.income,
    this.expense,
    this.utilization,
    this.archived = false,
    this.preferred = false,
    this.sharedBalance = false,
    this.onTap,
    this.holder = '',
    this.lastFour = '',
    this.accent = 0,
    this.outstandingLabel,
  });

  static const _cardColors = [
    [Color(0xFF103C2D), Color(0xFF1C6B4C)],
    [Color(0xFF1B2F52), Color(0xFF2F4F8A)],
    [Color(0xFF4A1F33), Color(0xFF7A3959)],
    [Color(0xFF4B3416), Color(0xFF785225)],
    [Color(0xFF2A2747), Color(0xFF46436D)],
  ];
  static const icons = [
    Icons.account_balance_outlined,
    Icons.wallet_outlined,
    Icons.credit_card_outlined,
    Icons.savings_outlined,
    Icons.payments_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    final pair = _cardColors[color.clamp(0, _cardColors.length - 1)];
    final s = AppLocalizations.of(context);
    final ink = Colors.white;
    final soft = Colors.white.withValues(alpha: 0.72);
    final shown = isCredit ? (outstanding ?? balance) : balance;
    return Semantics(
      button: onTap != null,
      label:
          '$name, $typeLabel, ${isCredit
              ? (outstandingLabel ?? s.outstanding)
              : sharedBalance
              ? s.sharedBankBalance
              : s.availableBalance} $shown',
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Brand.cardRadius),
            color: pair.first,
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(Brand.cardRadius),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                icons[icon.clamp(0, icons.length - 1)],
                                size: 24,
                                color: ink,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      typeLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: soft,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: ink,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (preferred)
                                Tooltip(
                                  message: s.defaultAccount,
                                  child: Icon(
                                    Icons.star_rounded,
                                    color: ink,
                                    size: 18,
                                  ),
                                ),
                              if (archived)
                                Padding(
                                  padding: const EdgeInsets.only(left: 6),
                                  child: Icon(
                                    Icons.archive_outlined,
                                    color: soft,
                                    size: 18,
                                  ),
                                ),
                              if (history != null) ...[
                                const SizedBox(width: 12),
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth:
                                        MediaQuery.sizeOf(context).width * .4,
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        isCredit
                                            ? (outstandingLabel ??
                                                  s.outstanding)
                                            : sharedBalance
                                            ? s.sharedBankBalance
                                            : s.availableBalance,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: soft,
                                        ),
                                        textAlign: TextAlign.right,
                                      ),
                                      MoneyText(
                                        shown,
                                        align: TextAlign.right,
                                        style: TextStyle(
                                          color: ink,
                                          fontSize: 22,
                                          fontWeight: FontWeight.w600,
                                          height: 1.1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (holder.isNotEmpty || lastFour.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                if (holder.isNotEmpty)
                                  Expanded(
                                    child: Text(
                                      holder,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: soft,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                if (holder.isNotEmpty && lastFour.isNotEmpty)
                                  const SizedBox(width: 8),
                                if (lastFour.isNotEmpty)
                                  Text(
                                    '••••  $lastFour',
                                    style: TextStyle(
                                      fontSize: 14,
                                      letterSpacing: 1.5,
                                      color: Color.lerp(
                                        _cardColors[accent.clamp(0, 4)].last,
                                        Colors.white,
                                        .7,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                          if (history == null) ...[
                            const Spacer(),
                            Text(
                              isCredit
                                  ? (outstandingLabel ?? s.outstanding)
                                  : sharedBalance
                                  ? s.sharedBankBalance
                                  : s.availableBalance,
                              style: TextStyle(fontSize: 12, color: soft),
                            ),
                            const SizedBox(height: 2),
                            MoneyText(
                              shown,
                              style: TextStyle(
                                color: ink,
                                fontSize: 28,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.4,
                                height: 1.1,
                              ),
                            ),
                          ],
                          if (history != null) ...[
                            const SizedBox(height: 12),
                            history!,
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.income,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: soft,
                                        ),
                                      ),
                                      MoneyText(
                                        income ?? '—',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: ink,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        s.expense,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: soft,
                                        ),
                                      ),
                                      MoneyText(
                                        expense ?? '—',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: ink,
                                        ),
                                        align: TextAlign.right,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (isCredit && utilization != null) ...[
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    available ?? '',
                                    style: TextStyle(fontSize: 12, color: soft),
                                  ),
                                ),
                                Text(
                                  '${(utilization! * 100).round()}%',
                                  semanticsLabel:
                                      '${s.utilization} ${(utilization! * 100).round()}%',
                                  style: TextStyle(fontSize: 12, color: soft),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  final EdgeInsetsGeometry padding;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.padding = const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
  });

  @override
  Widget build(BuildContext context) {
    final c = Brand.colors(context);
    return Padding(
      padding: padding,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: c.elevated,
                shape: BoxShape.circle,
                border: Border.all(color: c.border),
              ),
              child: Icon(icon, size: 25, color: c.muted),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            if (message != null) ...[
              const SizedBox(height: 4),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: c.muted, height: 1.4),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 14), action!],
          ],
        ),
      ),
    );
  }
}

/// Small status pill for budgets, loans, IOUs and account types.
class StatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  const StatusPill(this.label, {super.key, required this.color, this.icon});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: Brand.isDark(context) ? 0.20 : 0.11),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(
            icon,
            size: 12,
            color: Brand.statusForeground(color, Theme.of(context).brightness),
          ),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Brand.statusForeground(
                color,
                Theme.of(context).brightness,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Consistent bottom-sheet entry point. Keyboard-aware and width-limited.
Future<T?> showPaisaroSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool useSafeArea = true,
  bool dragHandle = true,
  Color? backgroundColor,
  ShapeBorder? shape,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: isScrollControlled,
  useSafeArea: useSafeArea,
  showDragHandle: dragHandle,
  shape: shape,
  sheetAnimationStyle: AnimationStyle(
    duration: Brand.motion(context, const Duration(milliseconds: 280)),
    reverseDuration: Brand.motion(context, Brand.normal),
  ),
  backgroundColor: backgroundColor ?? Theme.of(context).colorScheme.surface,
  builder: (ctx) => GlassInk(child: builder(ctx)),
);

/// Rounded tooltip-like icon container used by quick actions.
class QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const QuickAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = Brand.colors(context);
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Brand.radiusMd),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlassIcon(icon, size: 46),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                // Capped so a word does not split ("Budget s") at 200 % text.
                textScaler: MediaQuery.textScalerOf(context)
                    .clamp(maxScaleFactor: 1.35),
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(height: 1.2, color: c.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Empty/error illustration for the whole screen.
class FullScreenMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  const FullScreenMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final c = Brand.colors(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: c.elevated,
                shape: BoxShape.circle,
                border: Border.all(color: c.border),
              ),
              child: Icon(icon, size: 32, color: c.muted),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: c.muted, height: 1.5, fontSize: 13),
            ),
            if (action != null) ...[const SizedBox(height: 18), action!],
          ],
        ),
      ),
    );
  }
}

/// Number of grid columns that keeps cards readable while filling width.
int responsiveColumns(double width, {double min = 106}) =>
    math.max(2, (width / min).floor());

/// Caps page content on tablets, foldables and desktop windows while leaving
/// the phone layout untouched (below [max] this is a no-op).
class PageWidth extends StatelessWidget {
  const PageWidth({super.key, required this.child});
  final Widget child;
  static const double max = 720;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: max),
      child: child,
    ),
  );
}
