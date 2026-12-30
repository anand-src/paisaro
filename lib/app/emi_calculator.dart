import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:paisaro_glass/paisaro_glass.dart';

import '../core/emi.dart';
import '../core/money.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';

/// Full-page EMI calculator matching reference state 006.
///
/// Uses the same [schedule] calculation as the previous dialog; only the
/// presentation changed.
class EmiCalculatorPage extends StatefulWidget {
  const EmiCalculatorPage({super.key, required this.money});
  final String Function(int) money;

  @override
  State<EmiCalculatorPage> createState() => _EmiCalculatorPageState();
}

class _EmiCalculatorPageState extends State<EmiCalculatorPage> {
  final principal = TextEditingController(text: '48000');
  final rate = TextEditingController(text: '12');
  final months = TextEditingController(text: '12');
  List<Installment>? result;
  String? error;

  AppLocalizations get s => AppLocalizations.of(context);

  @override
  void initState() {
    super.initState();
    _calculate();
  }

  @override
  void dispose() {
    principal.dispose();
    rate.dispose();
    months.dispose();
    super.dispose();
  }

  void _calculate() {
    try {
      final plan = schedule(
        parsePaise(principal.text.replaceAll(',', '').trim()),
        parsePaise(rate.text.trim()),
        int.parse(months.text.trim()),
      );
      setState(() {
        result = plan;
        error = null;
      });
    } on FormatException {
      setState(() {
        result = null;
        error = s.failed;
      });
    }
  }

  void _reset() {
    principal.text = '48000';
    rate.text = '12';
    months.text = '12';
    _calculate();
  }

  void _setMonths(int value) {
    months.text = '$value';
    _calculate();
  }

  int get _emi => result!.first.principal + result!.first.interest;
  int get _totalPrincipal =>
      result!.fold(0, (sum, item) => sum + item.principal);
  int get _totalInterest => result!.fold(0, (sum, item) => sum + item.interest);
  int get _totalPayment => _totalPrincipal + _totalInterest;

  (String, String) _parts(int value) {
    final text = rupees(value).replaceAll('₹', '');
    final negative = text.startsWith('−');
    final body = negative ? text.substring(1) : text;
    final dot = body.lastIndexOf('.');
    final whole = dot < 0 ? body : body.substring(0, dot);
    final fraction = dot < 0 ? '.00' : body.substring(dot);
    return ('${negative ? '−' : ''}$whole', fraction);
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool integer = false,
    String? prefix,
    String? suffix,
  }) => TextField(
    controller: controller,
    keyboardType: TextInputType.numberWithOptions(decimal: !integer),
    inputFormatters: integer ? [FilteringTextInputFormatter.digitsOnly] : null,
    onChanged: (_) => _calculate(),
    style: glassText(16, weight: FontWeight.w600),
    decoration: GlassInputDecoration(
      labelText: label,
      labelStyle: glassText(
        12.5,
        family: 'Inter',
        color: GlassScope.of(context).secondaryInk,
      ),
      prefixText: prefix,
      suffixText: suffix,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(vertical: 6),
    ),
  );

  Widget _summary() {
    final share = _totalPayment == 0 ? 0.0 : _totalPrincipal / _totalPayment;
    final percent = (share * 100).toStringAsFixed(1);
    final interestPercent = (100 - share * 100).toStringAsFixed(1);
    final (whole, fraction) = _parts(_emi);
    return GlassPanel(
      radius: 23,
      light: true,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.estimatedEmi,
            style: glassText(
              13,
              family: 'Inter',
              color: GlassScope.of(context).secondaryInk,
            ),
          ),
          const SizedBox(height: 4),
          GlassAmount(
            whole: whole,
            fraction: fraction,
            spoken: widget.money(_emi),
            symbol: '₹',
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 6,
              child: Row(
                children: [
                  Expanded(
                    flex: (share * 1000).round().clamp(1, 999),
                    child: const ColoredBox(color: Color(0xFFFF6B85)),
                  ),
                  Expanded(
                    flex: (1000 - share * 1000).round().clamp(1, 999),
                    child: const ColoredBox(color: Color(0xFF3A3640)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${s.principal} · $percent%',
                  style: glassText(12.5, family: 'Inter'),
                ),
              ),
              Text(
                '${s.interest} · $interestPercent%',
                style: glassText(12.5, family: 'Inter'),
              ),
            ],
          ),
          Divider(height: 22, color: GlassScope.of(context).hairline),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.totalInterest,
                      style: glassText(
                        12.5,
                        family: 'Inter',
                        color: GlassScope.of(context).secondaryInk,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.money(_totalInterest),
                      style: glassText(16, weight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 38, color: GlassScope.of(context).hairline),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.totalPayment,
                      style: glassText(
                        12.5,
                        family: 'Inter',
                        color: GlassScope.of(context).secondaryInk,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.money(_totalPayment),
                      style: glassText(16, weight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final muted = Brand.colors(context).muted;
    return GlassCanvas(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            18 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Row(
                children: [
                  GlassTap(
                    label: s.close,
                    onTap: () => Navigator.pop(context),
                    child: GlassPanel(
                      radius: 22,
                      light: true,
                      padding: const EdgeInsets.all(9),
                      child: const Icon(Icons.arrow_back_rounded, size: 22),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      s.emiCalculator,
                      textAlign: TextAlign.center,
                      style: glassText(
                        19,
                        weight: FontWeight.w600,
                        spacing: -.45,
                      ),
                    ),
                  ),
                  GlassTap(
                    label: s.reset,
                    onTap: _reset,
                    child: GlassPanel(
                      radius: 22,
                      light: true,
                      padding: const EdgeInsets.all(9),
                      child: const Icon(Icons.refresh_rounded, size: 22),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (result != null)
              _summary()
            else
              GlassPanel(
                radius: 23,
                light: true,
                padding: const EdgeInsets.all(16),
                child: Text(
                  error ?? s.failed,
                  style: glassText(13, color: GlassScope.of(context).negative),
                ),
              ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 8),
              child: Text(
                s.loanDetails,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            GlassPanel(
              radius: 20,
              light: true,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: _field(principal, s.loanAmount, prefix: '₹ '),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: GlassPanel(
                    radius: 20,
                    light: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: _field(rate, s.annualRate, suffix: '%'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GlassPanel(
                    radius: 20,
                    light: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: _field(months, s.tenure, integer: true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in [6, 12, 24])
                  GlassTap(
                    label: '$option ${s.monthsShort}',
                    selected: months.text.trim() == '$option',
                    onTap: () => _setMonths(option),
                    child: GlassPanel(
                      light: true,
                      filled: months.text.trim() == '$option',
                      radius: 22,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 9,
                      ),
                      child: Text(
                        '$option ${s.monthsShort}',
                        style: glassText(
                          13,
                          family: 'DM',
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 8),
              child: Text(
                s.repaymentSplit,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            GlassGroup(
              composer: true,
              children: [
                GlassCell(
                  title: s.principal,
                  icon: 'g127358cfe',
                  value: widget.money(_totalPrincipal),
                ),
                GlassCell(
                  title: s.interest,
                  icon: 'g3f5074f78',
                  value: widget.money(_totalInterest),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              s.estimateNote,
              textAlign: TextAlign.center,
              style: glassText(12.5, family: 'Inter', color: muted),
            ),
            const SizedBox(height: 14),
            GlassAction(
              text: s.calculate,
              leading: const GlassGlyph('g2be51ad64', size: 20),
              onPressed: _calculate,
            ),
          ],
        ),
      ),
    );
  }
}
