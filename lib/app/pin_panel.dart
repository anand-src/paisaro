import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import '../core/lock_crypto.dart';
import '../l10n/app_localizations.dart';

/// Glass PIN surface shared by set-PIN, confirm-PIN and unlock.
///
/// The owner chose the phone's numeric keyboard, so this is one secure,
/// obscured text field per active step instead of an app-rendered digit pad.
/// The field keeps the existing length rules and the parent keeps the existing
/// hashing, throttling and session logic.
class PinPanel extends StatefulWidget {
  const PinPanel({
    super.key,
    required this.value,
    required this.onChanged,
    required this.onUnlock,
    this.onBiometric,
    this.onCancel,
    this.busy = false,
    this.error,
    this.title,
    this.subtitle,
    this.onBack,
    this.symbol = Icons.lock_outline_rounded,
    this.autofocus = true,
  });
  final String value;
  final ValueChanged<String> onChanged;
  final VoidCallback onUnlock;
  final VoidCallback? onBiometric;
  final VoidCallback? onCancel;
  final bool busy, autofocus;
  final String? error;
  final String? title, subtitle;
  final VoidCallback? onBack;
  final IconData symbol;

  @override
  State<PinPanel> createState() => _PinPanelState();
}

class _PinPanelState extends State<PinPanel> {
  late final TextEditingController _controller;
  late final FocusNode _focus;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
    _focus = FocusNode();
  }

  @override
  void didUpdateWidget(covariant PinPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The parent owns the PIN (it clears it after each step). Mirror it here
    // without firing onChanged, and put the caret at the end.
    if (_controller.text != widget.value) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
    // A failed or cancelled biometric hands control back to the PIN.
    if (widget.error != null &&
        widget.error != oldWidget.error &&
        widget.onBiometric != null &&
        !widget.busy) {
      _focus.requestFocus();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _canSubmit => !widget.busy && widget.value.length >= pinMinLength;

  Widget _field(BuildContext context) {
    final s = AppLocalizations.of(context);
    final scope = GlassScope.of(context);
    final skin = scope.skin;
    return GlassPanel(
      light: true,
      radius: 23,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: TextField(
        key: const ValueKey('pin-field'),
        controller: _controller,
        focusNode: _focus,
        autofocus: widget.autofocus,
        enabled: !widget.busy,
        obscureText: true,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.done,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(pinMaxLength),
        ],
        enableSuggestions: false,
        autocorrect: false,
        enableIMEPersonalizedLearning: false,
        smartDashesType: SmartDashesType.disabled,
        smartQuotesType: SmartQuotesType.disabled,
        onChanged: widget.onChanged,
        // The IME action runs the same guarded validation as the Unlock
        // button; dismissing the keyboard alone never authenticates.
        onSubmitted: (_) {
          if (_canSubmit) widget.onUnlock();
        },
        style: glassText(22, family: 'DM', weight: FontWeight.w500, spacing: 8),
        cursorColor: skin.accent,
        decoration: GlassInputDecoration(
          isDense: true,
          hintText: s.enterPin,
          hintStyle: glassText(
            15,
            family: 'Inter',
            color: scope.light ? scope.mutedInk : skin.muted,
            spacing: -.2,
          ),
          suffixIcon: widget.onBiometric == null
              ? null
              : Semantics(
                  label: s.useBiometrics,
                  button: true,
                  // No Tooltip here: LockGate paints above the Navigator's
                  // Overlay, and a Tooltip without an Overlay asserts.
                  child: IconButton(
                    onPressed: widget.busy
                        ? null
                        : () {
                            // Never leave the keyboard open behind the
                            // biometric prompt.
                            _focus.unfocus();
                            widget.onBiometric!();
                          },
                    icon: const Icon(Icons.fingerprint, size: 24),
                  ),
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final skin = GlassScope.of(context).skin;
    final scope = GlassScope.of(context);
    final dots = widget.value.length.clamp(pinMinLength, pinMaxLength);
    return GlassCanvas(
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              24,
              12,
              24,
              24 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.onBack != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: GlassTap(
                        label: MaterialLocalizations.of(context)
                            .backButtonTooltip,
                        onTap: widget.onBack,
                        child: GlassPanel(
                          light: true,
                          radius: 30,
                          padding: EdgeInsets.zero,
                          child: const SizedBox.square(
                            dimension: 41,
                            child: Center(
                              child: GlassGlyph('g7bd42deba', size: 20),
                            ),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 138,
                    child: Center(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 138,
                            height: 138,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: scope.light
                                    ? const Color(0x141c1822)
                                    : Colors.white.withValues(alpha: 0.05),
                              ),
                            ),
                          ),
                          Container(
                            width: 108,
                            height: 108,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: scope.light
                                    ? const Color(0x1f1c1822)
                                    : Colors.white.withValues(alpha: 0.07),
                              ),
                            ),
                          ),
                          Container(
                            width: 78,
                            height: 78,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color.alphaBlend(
                                    Colors.white.withValues(alpha: 0.35),
                                    skin.accent,
                                  ),
                                  skin.accent.withValues(alpha: 0.55),
                                ],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.2),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: skin.accent.withValues(alpha: 0.25),
                                  blurRadius: 21,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Icon(
                                widget.symbol,
                                size: 34,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Text(
                    widget.title ?? s.paisaroLocked,
                    textAlign: TextAlign.center,
                    style: glassText(
                      25,
                      weight: FontWeight.w600,
                      spacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.subtitle ?? s.enterPin,
                    textAlign: TextAlign.center,
                    style: glassText(
                      13.5,
                      family: 'Inter',
                      color: scope.light ? scope.mutedInk : skin.muted,
                      spacing: -0.18,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Semantics(
                    key: ValueKey('pin-dots-$dots'),
                    label: '${s.pin}: ${widget.value.length} / $pinMaxLength',
                    excludeSemantics: true,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < dots; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 11),
                            child: Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i < widget.value.length
                                    ? skin.accent
                                    : Colors.transparent,
                                border: Border.all(
                                  color: i < widget.value.length
                                      ? skin.accent
                                      : scope.light
                                      ? const Color(0x591c1822)
                                      : Colors.white.withValues(alpha: 0.35),
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (widget.error != null)
                    Semantics(
                      liveRegion: true,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          widget.error!,
                          textAlign: TextAlign.center,
                          style: glassText(
                            12.5,
                            family: 'Inter',
                            color: const Color(0xFFFF8797),
                          ),
                        ),
                      ),
                    ),
                  _field(context),
                  const SizedBox(height: 12),
                  GlassAction(
                    text: s.unlock,
                    busy: widget.busy,
                    leading: const GlassGlyph('g34fcf2b4f', size: 20),
                    onPressed: _canSubmit ? widget.onUnlock : null,
                  ),
                  if (widget.onCancel != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: TextButton(
                        onPressed: widget.onCancel,
                        child: Text(
                          s.cancel,
                          style: glassText(13.5, color: skin.muted),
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
  }
}

/// 035/036 - dedicated glass set-PIN and confirm-PIN flow.
class PinSetupPage extends StatefulWidget {
  const PinSetupPage({super.key, this.change = false});
  final bool change;

  @override
  State<PinSetupPage> createState() => _PinSetupPageState();
}

class _PinSetupPageState extends State<PinSetupPage> {
  AppLocalizations get s => AppLocalizations.of(context);
  String pin = '';
  String? first;
  String? error;

  void _changed(String value) {
    setState(() {
      pin = value;
      error = null;
    });
  }

  void _next() {
    if (!validPin(pin)) {
      setState(() => error = s.pinInvalid);
      return;
    }
    if (first == null) {
      setState(() {
        first = pin;
        pin = '';
        error = null;
      });
      return;
    }
    if (first != pin) {
      setState(() {
        error = s.pinMismatch;
        pin = '';
      });
      return;
    }
    Navigator.pop(context, pin);
  }

  void _back() {
    if (first != null) {
      setState(() {
        first = null;
        pin = '';
        error = null;
      });
    } else {
      Navigator.maybePop(context);
    }
  }

  @override
  Widget build(BuildContext context) => PinPanel(
    value: pin,
    onChanged: _changed,
    onUnlock: _next,
    onBack: _back,
    symbol: Icons.key_rounded,
    error: error,
    title: first == null ? s.setPin : s.confirmPin,
    subtitle: first == null ? s.pin : s.confirmPin,
  );
}
