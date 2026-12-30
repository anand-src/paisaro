import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

/// Shared presentation for the account and card screens. Financial values are
/// always supplied by the caller, already formatted and privacy-filtered.

GlassSkin accountSkin(BuildContext context) => GlassScope.of(context).skin;

TextStyle accountText(
  double size, {
  FontWeight weight = FontWeight.w500,
  String family = 'Jakarta',
  Color? color,
  double spacing = -.18,
}) => glassText(
  size,
  family: family,
  weight: weight,
  spacing: spacing,
  // No hardcoded white default: text inherits the enclosing style, which is
  // dark ink on the light glass and white ink on the dark glass. Callers on a
  // permanently dark surface (the account card) set white explicitly.
  color: color,
);

Color accountMutedColor(BuildContext context) {
  final scope = GlassScope.of(context);
  return scope.light ? scope.mutedInk : scope.skin.muted;
}

/// The skin link colour is tuned for dark glass; on the light glass the
/// stronger accent keeps the same meaning with readable contrast.
Color accountLink(BuildContext context) {
  final scope = GlassScope.of(context);
  return scope.link;
}

TextStyle accountMuted(BuildContext context, [double size = 12]) =>
    accountText(size, family: 'Inter', color: accountMutedColor(context));

String accountGlyph(String kind) => switch (kind) {
  'Bank' => 'gaebcabc89',
  'Savings' => 'gdb9b5df8d',
  'Cash' => 'g05f3c3574',
  'Wallet' => 'g26e9cbccb',
  'UPI' => 'g4aad6a39a',
  'Debit' || 'Credit' => 'gf9c776e1d',
  _ => 'gaebcabc89',
};

Color accountTint(String kind) => switch (kind) {
  'Bank' || 'UPI' => const Color(0xFF8DBEFF),
  'Savings' => const Color(0xFFF7C47C),
  'Cash' => const Color(0xFF80CEC4),
  'Wallet' => const Color(0xFFBCA0FF),
  'Debit' => const Color(0xFFA2DB8D),
  'Credit' => const Color(0xFFFF8797),
  _ => const Color(0xFF8DBEFF),
};

const _accountGradients = <List<Color>>[
  [Color(0xFFD02B51), Color(0xFF9C123F), Color(0xFF4D0D30)],
  [Color(0xFF2763D8), Color(0xFF1745AB), Color(0xFF101D59)],
  [Color(0xFFAA317D), Color(0xFF84215F), Color(0xFF440D42)],
  [Color(0xFFA95817), Color(0xFF853916), Color(0xFF482019)],
  [Color(0xFF7245DB), Color(0xFF5228AA), Color(0xFF271454)],
];

List<Color> accountGradient(int? color) =>
    _accountGradients[(color ?? 0).clamp(0, _accountGradients.length - 1)];

class AccountTopBar extends StatelessWidget {
  const AccountTopBar({
    super.key,
    required this.title,
    this.onBack,
    this.actionGlyph,
    this.actionLabel,
    this.onAction,
  });
  final String title;
  final VoidCallback? onBack;
  final String? actionGlyph, actionLabel;
  final VoidCallback? onAction;

  static Widget circle({
    required String glyph,
    required String label,
    VoidCallback? onTap,
    double size = 41,
  }) => SizedBox.square(
    dimension: 48,
    child: Center(
      child: GlassTap(
        label: label,
        onTap: onTap,
        child: GlassPanel(
          light: true,
          radius: 30,
          padding: EdgeInsets.zero,
          child: SizedBox.square(
            dimension: size,
            child: Center(child: GlassGlyph(glyph, size: 20)),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 55,
    child: Row(
      children: [
        if (onBack != null)
          circle(
            glyph: 'g7bd42deba',
            label: MaterialLocalizations.of(context).backButtonTooltip,
            onTap: onBack,
          )
        else
          const SizedBox(width: 48),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: accountText(18, weight: FontWeight.w600, spacing: -.55),
          ),
        ),
        if (actionGlyph != null)
          circle(
            glyph: actionGlyph!,
            label: actionLabel ?? title,
            onTap: onAction,
          )
        else
          const SizedBox(width: 48),
      ],
    ),
  );
}

class AccountSectionTitle extends StatelessWidget {
  const AccountSectionTitle(
    this.title, {
    super.key,
    this.action,
    this.onAction,
    this.padding = const EdgeInsets.fromLTRB(2, 0, 2, 8),
  });
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: accountText(16, weight: FontWeight.w600, spacing: -.45),
          ),
        ),
        if (action != null)
          Flexible(
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(48, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  action!,
                  textAlign: TextAlign.end,
                  style: accountText(
                    12.5,
                    weight: FontWeight.w500,
                    color: accountLink(context),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class AccountGlassPage extends StatelessWidget {
  const AccountGlassPage({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    body: GlassCanvas(
      child: SafeArea(
        child: DefaultTextStyle(
          style: accountText(14, color: GlassScope.of(context).ink),
          child: child,
        ),
      ),
    ),
  );
}

class AccountGroup extends StatelessWidget {
  const AccountGroup({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => GlassPanel(
    light: true,
    radius: 23,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0)
            Divider(
              height: 1,
              indent: 49,
              color: GlassScope.of(context).hairline,
            ),
          children[i],
        ],
      ],
    ),
  );
}

/// Give long balances the full row before scaling, keeping every digit.
class AccountValueRow extends StatelessWidget {
  const AccountValueRow({super.key, required this.info, required this.value});
  final Widget info;
  final String value;

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return info;
    final style = accountText(14, weight: FontWeight.w600, spacing: -.28);
    final amount = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(value, style: style, maxLines: 1),
    );
    return LayoutBuilder(
      builder: (context, box) {
        final measure = TextPainter(
          text: TextSpan(text: value, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout();
        final stack =
            measure.width > box.maxWidth * .56 ||
            box.maxWidth < 190 ||
            MediaQuery.textScalerOf(context).scale(14) > 17;
        measure.dispose();
        return stack
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [info, const SizedBox(height: 4), amount],
              )
            : Row(
                children: [
                  Expanded(child: info),
                  const SizedBox(width: 8),
                  amount,
                ],
              );
      },
    );
  }
}

class AccountCell extends StatelessWidget {
  const AccountCell({
    super.key,
    required this.title,
    this.glyph = '',
    this.subtitle,
    this.value,
    this.tint,
    this.onTap,
    this.trailing,
    this.dense = false,
    this.leadingWidget,
  });
  final String title, glyph;
  final String? subtitle, value;
  final Color? tint;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool dense;
  final Widget? leadingWidget;

  @override
  Widget build(BuildContext context) {
    final color = tint == null
        ? accountLink(context)
        : GlassScope.of(context).readableTint(tint!);
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: accountText(14, weight: FontWeight.w500, spacing: -.2),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 3),
          Text(
            subtitle!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: accountText(
              12,
              family: 'Inter',
              color: accountMutedColor(context),
              spacing: -.1,
            ),
          ),
        ],
      ],
    );
    final right = trailing;
    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: dense ? 50 : 53),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            leadingWidget ??
                Container(
                  width: 37,
                  height: 37,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .09),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .05),
                    ),
                  ),
                  child: Center(
                    child: GlassGlyph(glyph, size: 20, color: color),
                  ),
                ),
            const SizedBox(width: 12),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  if (right == null) {
                    return value == null
                        ? info
                        : AccountValueRow(info: info, value: value!);
                  }
                  if (box.maxWidth < 190 ||
                      MediaQuery.textScalerOf(context).scale(14) > 17) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [info, const SizedBox(height: 4), right],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: info),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: right,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            if (onTap != null && trailing == null)
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: GlassGlyph(
                  'g869254026',
                  size: 16,
                  color: GlassScope.of(context).mutedInk,
                ),
              ),
          ],
        ),
      ),
    );
    return onTap == null ? row : GlassTap(onTap: onTap, child: row);
  }
}

class _SwooshPainter extends CustomPainter {
  const _SwooshPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final band = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * .18
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0x33FFFFFF), Color(0x00FFFFFF)],
      ).createShader(rect);
    final path = Path()
      ..moveTo(size.width * .42, -size.height * .25)
      ..cubicTo(
        size.width * .84,
        size.height * .16,
        size.width * .64,
        size.height * .65,
        size.width * 1.18,
        size.height * .78,
      );
    canvas.drawPath(path, band);

    final inner = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * .055
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x26FFFFFF), Color(0x00FFFFFF)],
      ).createShader(rect);
    final second = Path()
      ..moveTo(size.width * .50, -size.height * .2)
      ..cubicTo(
        size.width * .95,
        size.height * .2,
        size.width * .7,
        size.height * .7,
        size.width * 1.2,
        size.height * .9,
      );
    canvas.drawPath(second, inner);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class AccountGlassTile extends StatelessWidget {
  const AccountGlassTile({
    super.key,
    required this.name,
    required this.typeLabel,
    required this.balance,
    required this.kind,
    required this.color,
    this.holder = '',
    this.lastFour = '',
    this.onTap,
    this.onMore,
    this.moreLabel,
    this.preferred = false,
    this.archived = false,
    this.pageLabel,
  });
  final String name, typeLabel, balance, kind, holder, lastFour;
  final int color;
  final VoidCallback? onTap, onMore;
  final String? moreLabel;
  final bool preferred, archived;
  final String? pageLabel;

  static double heightFor(BuildContext context, double width) => math.max(
    164,
    width.clamp(320, 440) / 1.94 +
        (MediaQuery.textScalerOf(context).scale(14) - 14).clamp(0, 24) * 8,
  );

  @override
  Widget build(BuildContext context) {
    final pair = accountGradient(color);
    final content = Semantics(
      container: true,
      label: pageLabel,
      button: onTap != null,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: pair,
            ),
            border: Border.all(color: Colors.white.withValues(alpha: .13)),
          ),
          // The card gradient is always dark, so its content stays light even
          // when the surrounding page uses light glass.
          child: DefaultTextStyle(
            style: accountText(14, color: Colors.white),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const IgnorePointer(
                    child: CustomPaint(painter: _SwooshPainter()),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: .04),
                          Colors.transparent,
                        ],
                        stops: const [0, .35],
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 16, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              GlassGlyph(
                                accountGlyph(kind),
                                size: 21,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: accountText(
                                    15,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (archived)
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: GlassGlyph(
                                    'g26e9cbccb',
                                    size: 16,
                                    color: Colors.white70,
                                  ),
                                ),
                              if (preferred)
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: Icon(
                                    Icons.star_rounded,
                                    color: Colors.white.withValues(alpha: .8),
                                    size: 16,
                                  ),
                                ),
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth:
                                      MediaQuery.sizeOf(context).width * .26,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: .20),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(
                                    typeLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.end,
                                    style: accountText(
                                      12,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              if (onMore != null) ...[
                                const SizedBox(width: 2),
                                // Keeps a 48dp touch target around a small glyph.
                                IconButton(
                                  constraints: const BoxConstraints.tightFor(
                                    width: 48,
                                    height: 48,
                                  ),
                                  padding: EdgeInsets.zero,
                                  tooltip: moreLabel,
                                  onPressed: onMore,
                                  icon: Icon(
                                    Icons.more_horiz,
                                    size: 20,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  balance,
                                  maxLines: 1,
                                  style: accountText(
                                    33,
                                    weight: FontWeight.w600,
                                    spacing: -.85,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          LayoutBuilder(
                            builder: (context, box) => Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    holder,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: accountText(
                                      12.5,
                                      family: 'Inter',
                                      color: Colors.white.withValues(
                                        alpha: .89,
                                      ),
                                    ),
                                  ),
                                ),
                                if (lastFour.isNotEmpty) ...[
                                  const SizedBox(width: 8),
                                  ConstrainedBox(
                                    // Never let the masked digits overflow a
                                    // narrow card at large text scales.
                                    constraints: BoxConstraints(
                                      maxWidth: box.maxWidth * .45,
                                    ),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerRight,
                                      child: Text(
                                        '••••  $lastFour',
                                        maxLines: 1,
                                        style: accountText(
                                          14,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return content;
  }
}

class AccountActionOrb extends StatelessWidget {
  const AccountActionOrb({
    super.key,
    required this.glyph,
    required this.label,
    this.onTap,
    this.filled = false,
    this.tint,
  });
  final String glyph, label;
  final VoidCallback? onTap;
  final bool filled;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final skin = accountSkin(context);
    return GlassTap(
      label: label,
      onTap: onTap,
      child: SizedBox(
        width: 74,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            filled
                ? Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: skin.accent,
                      boxShadow: [
                        BoxShadow(
                          color: skin.accent.withValues(alpha: .24),
                          blurRadius: 22,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: GlassGlyph(glyph, size: 26, color: Colors.white),
                    ),
                  )
                : GlassPanel(
                    light: true,
                    radius: 30,
                    padding: EdgeInsets.zero,
                    child: SizedBox.square(
                      dimension: 58,
                      child: Center(
                        child: GlassGlyph(
                          glyph,
                          size: 23,
                          color: tint == null
                              ? GlassScope.of(context).ink
                              : GlassScope.of(context).readableTint(tint!),
                        ),
                      ),
                    ),
                  ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: 1.35),
              style: accountText(
                12,
                family: 'Inter',
                color: GlassScope.of(context).ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AccountMetricPair extends StatelessWidget {
  const AccountMetricPair({
    super.key,
    required this.leftLabel,
    required this.leftValue,
    required this.rightLabel,
    required this.rightValue,
    this.leftColor,
    this.rightColor,
  });
  final String leftLabel, leftValue, rightLabel, rightValue;
  final Color? leftColor, rightColor;

  @override
  Widget build(BuildContext context) => GlassPanel(
    light: true,
    radius: 23,
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
    child: IntrinsicHeight(
      child: Row(
        children: [
          Expanded(child: _metric(context, leftLabel, leftValue, leftColor)),
          VerticalDivider(
            width: 24,
            thickness: 1,
            color: GlassScope.of(context).hairline,
          ),
          Expanded(child: _metric(context, rightLabel, rightValue, rightColor)),
        ],
      ),
    ),
  );

  Widget _metric(
    BuildContext context,
    String label,
    String value,
    Color? color,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(label, style: accountMuted(context, 12)),
      const SizedBox(height: 6),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          value,
          maxLines: 1,
          style: accountText(
            19,
            weight: FontWeight.w600,
            color: color == null
                ? null
                : GlassScope.of(context).readableTint(color),
            spacing: -.4,
          ),
        ),
      ),
    ],
  );
}

/// Indian grouping for a raw digit string, without adding a currency symbol.
String groupIndianDigits(String digits) {
  if (digits.length <= 3) return digits;
  final last = digits.substring(digits.length - 3);
  final rest = digits.substring(0, digits.length - 3);
  final out = StringBuffer();
  for (var i = 0; i < rest.length; i++) {
    if (i > 0 && (rest.length - i).isEven) out.write(',');
    out.write(rest[i]);
  }
  return '$out,$last';
}

String compactRupees(String formatted) => formatted.replaceAll('₹', '').trim();

double accountUtilisation(int balance, int limit) =>
    limit <= 0 ? 0 : math.min(1, math.max(0, -balance / limit));
