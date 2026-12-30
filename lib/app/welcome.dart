import 'package:flutter/material.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import '../core/database.dart';
import '../core/money.dart';
import '../l10n/app_localizations.dart';
import 'account_widgets.dart';
import 'design.dart';
import 'profile.dart';

/// Three real first-run states: welcome, local profile, first account.
/// Existing users never enter this flow because it is driven by the same
/// `welcome_completed` / empty-ledger detection as before.
class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({
    super.key,
    required this.db,
    required this.onFinished,
    this.onLanguage,
  });
  final Ledger db;
  final Future<void> Function() onFinished;
  final ValueChanged<String>? onLanguage;
  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  int step = 0;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: step == 0,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && step > 0) setState(() => step--);
    },
    child: switch (step) {
      0 => WelcomePage(
        embedded: true,
        onContinue: () async => setState(() => step = 1),
      ),
      1 => ProfilePage(
        db: widget.db,
        createStarterAccounts: false,
        onLanguage: widget.onLanguage,
        onContinue: () async => setState(() => step = 2),
      ),
      _ => FirstAccountPage(
        db: widget.db,
        onBack: () => setState(() => step = 1),
        onFinished: widget.onFinished,
      ),
    },
  );
}

class FirstAccountPage extends StatefulWidget {
  const FirstAccountPage({
    super.key,
    required this.db,
    required this.onFinished,
    this.onBack,
  });
  final Ledger db;
  final Future<void> Function() onFinished;
  final VoidCallback? onBack;
  @override
  State<FirstAccountPage> createState() => _FirstAccountPageState();
}

class _FirstAccountPageState extends State<FirstAccountPage> {
  final name = TextEditingController(), opening = TextEditingController();
  String kind = 'Bank';
  bool busy = false;
  String? error;

  AppLocalizations get s => AppLocalizations.of(context);

  @override
  void dispose() {
    name.dispose();
    opening.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (busy) return;
    final label = name.text.trim();
    if (label.isEmpty) {
      setState(() => error = s.failed);
      return;
    }
    int amount;
    try {
      amount = opening.text.trim().isEmpty ? 0 : parsePaise(opening.text);
    } on FormatException {
      setState(
        () => error = s.checkTheAmountAndSelectionsAccountNamesMustBeUnique,
      );
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.db.transaction(() async {
        await widget.db.account(label, amount, kind: kind, preferred: true);
        await widget.db.setting('welcome_completed', 'true');
      });
      await widget.onFinished();
    } catch (_) {
      if (mounted) {
        setState(
          () => error = s.checkTheAmountAndSelectionsAccountNamesMustBeUnique,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = GlassScope.of(context);
    final types = <String, String>{
      'Bank': s.bank,
      'Cash': s.cash,
      'Wallet': s.wallet,
      'UPI': s.upi,
      'Savings': s.savingsAccount,
    };
    return AccountGlassPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: AccountTopBar(
              title: s.createFirstAccount,
              onBack: widget.onBack,
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 8, 21, 20),
              children: [
                GlassPanel(
                  light: true,
                  shine: true,
                  child: Row(
                    children: [
                      Icon(
                        Icons.account_balance_wallet_outlined,
                        color: scope.link,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          s.accountRequiredHelp,
                          style: accountText(
                            12.5,
                            family: 'Inter',
                            color: scope.secondaryInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                GlassPanel(
                  light: true,
                  child: Column(
                    children: [
                      TextField(
                        controller: name,
                        enabled: !busy,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: s.accountName,
                          prefixIcon: const Icon(
                            Icons.account_balance_outlined,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: kind,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: s.accountType),
                        items: [
                          for (final entry in types.entries)
                            DropdownMenuItem(
                              value: entry.key,
                              child: Text(entry.value),
                            ),
                        ],
                        onChanged: busy
                            ? null
                            : (value) {
                                if (value != null) setState(() => kind = value);
                              },
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: opening,
                        enabled: !busy,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: s.openingBalance,
                          prefixText: '₹ ',
                        ),
                      ),
                    ],
                  ),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 18),
                GlassAction(
                  text: s.createFirstAccount,
                  busy: busy,
                  leading: const GlassGlyph('g38e28494f', size: 20),
                  onPressed: busy ? null : _save,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A finite, native-vector introduction. No downloaded artwork, mock ledger
/// amounts, autoplay loop or additional login is involved.
class WelcomePage extends StatefulWidget {
  const WelcomePage({
    super.key,
    required this.onContinue,
    this.embedded = false,
  });
  final Future<void> Function() onContinue;
  final bool embedded;
  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  bool busy = false, failed = false;

  Future<void> _continue() async {
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      await widget.onContinue();
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context), c = Brand.colors(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final scope = GlassScope.of(context);
    final skin = GlassScope.of(context).skin;
    final tagline = s.tagline;
    final split = tagline.indexOf('. ');
    final firstLine = split < 0 ? tagline : tagline.substring(0, split + 1);
    final secondLine = split < 0 ? '' : tagline.substring(split + 2);

    Widget feature(String glyph, Color tint, String title, String subtitle) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: [
              Container(
                width: 37,
                height: 37,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: .09),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: scope.hairline),
                ),
                child: Center(child: GlassGlyph(glyph, size: 20, color: scope.readableTint(tint))),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: glassText(
                        14,
                        weight: FontWeight.w500,
                        spacing: -.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: glassText(
                        12,
                        family: 'Inter',
                        color: scope.secondaryInk,
                        spacing: -.1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

    final features = Column(
      children: [
        feature(
          'g4aad6a39a',
          const Color(0xFF80CEC4),
          s.onboardingOffline,
          s.manageYourMoneyOfflineYourRecordsStayOnThisDeviceKeepAnExternalBackupBeforeUninstalling,
        ),
        Divider(height: 1, indent: 49, color: scope.hairline),
        feature(
          'g958be4e99',
          const Color(0xFF8DBEFF),
          s.onboardingPrivacy,
          s.thisDevice,
        ),
      ],
    );

    final page = TweenAnimationBuilder<double>(
      tween: Tween(begin: reduced ? 1 : 0, end: 1),
      duration: reduced ? Duration.zero : const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
                    child: Opacity(
                      opacity: value,
                      child: Center(
                        child: Text(
                          'Paisaro',
                          style: glassText(
                            26,
                            family: 'Sora',
                            weight: FontWeight.w600,
                            spacing: -1.4,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Opacity(
                    opacity: value,
                    child: Center(
                      child: Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              skin.accent.withValues(alpha: .59),
                              skin.accent.withValues(alpha: .11),
                            ],
                          ),
                          border: Border.all(
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                ? Colors.white.withValues(alpha: .2)
                                : const Color(0x261c1822),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: skin.accent.withValues(alpha: .25),
                              blurRadius: 21,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: GlassGlyph('g26e9cbccb', size: 35),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Opacity(
                      opacity: value,
                      child: Column(
                        children: [
                          Text(
                            firstLine,
                            textAlign: TextAlign.center,
                            style: glassText(
                              31,
                              family: 'Sora',
                              weight: FontWeight.w600,
                              spacing: -1.65,
                            ),
                          ),
                          if (secondLine.isNotEmpty)
                            Text(
                              secondLine,
                              textAlign: TextAlign.center,
                              style: glassText(
                                31,
                                family: 'Sora',
                                weight: FontWeight.w600,
                                spacing: -1.65,
                                color: scope.link,
                              ),
                            ),
                          const SizedBox(height: 16),
                          Text(
                            s.welcomeDescription,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.55,
                              color: c.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 21),
                    child: Opacity(
                      opacity: value,
                      child: GlassPanel(
                        light: true,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 3,
                        ),
                        child: features,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: Opacity(
                      opacity: value,
                      child: Column(
                        children: [
                          if (failed)
                            Text(
                              s.failed,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          GlassAction(
                            text: s.getStarted,
                            busy: busy,
                            onPressed: busy ? null : _continue,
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
    return widget.embedded ? page : GlassCanvas(composer: true, child: page);
  }
}
