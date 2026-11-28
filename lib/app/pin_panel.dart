import 'package:flutter/material.dart';

import '../core/lock_crypto.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';

class PinPanel extends StatelessWidget {
  const PinPanel({
    super.key,
    required this.length,
    required this.onDigit,
    required this.onDelete,
    required this.onUnlock,
    this.onBiometric,
    this.onCancel,
    this.busy = false,
    this.error,
  });
  final int length;
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete, onUnlock;
  final VoidCallback? onBiometric;
  final VoidCallback? onCancel;
  final bool busy;
  final String? error;
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context), theme = Theme.of(context);
    return Material(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const PaisaroMark(size: 48),
                  const SizedBox(height: 24),
                  Text(
                    s.paisaroLocked,
                    style: theme.textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.enterPin,
                    style: theme.textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  Semantics(
                    label: '${s.pin}: $length / $pinMaxLength',
                    excludeSemantics: true,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < pinMaxLength; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 7),
                            child: AnimatedContainer(
                              duration: Brand.motion(
                                context,
                                const Duration(milliseconds: 120),
                              ),
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i < length
                                    ? theme.colorScheme.primary
                                    : Colors.transparent,
                                border: Border.all(
                                  color: theme.colorScheme.primary,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (error != null)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        error!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  for (final row in ['123', '456', '789'])
                    Row(
                      children: [
                        for (final digit in row.split(''))
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: SizedBox(
                                height: 56,
                                child: TextButton(
                                  onPressed: busy ? null : () => onDigit(digit),
                                  child: Text(
                                    digit,
                                    style: theme.textTheme.headlineSmall,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          label: s.useBiometrics,
                          child: IconButton(
                            onPressed: busy ? null : onBiometric,
                            icon: const Icon(Icons.fingerprint),
                            constraints: const BoxConstraints(minHeight: 56),
                          ),
                        ),
                      ),
                      Expanded(
                        child: SizedBox(
                          height: 56,
                          child: TextButton(
                            onPressed: busy ? null : () => onDigit('0'),
                            child: Text(
                              '0',
                              style: theme.textTheme.headlineSmall,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Semantics(
                          label: s.delete,
                          child: IconButton(
                            onPressed: busy ? null : onDelete,
                            icon: const Icon(Icons.backspace_outlined),
                            constraints: const BoxConstraints(minHeight: 56),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: busy || length < pinMinLength
                          ? null
                          : onUnlock,
                      child: busy
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(s.unlock),
                    ),
                  ),
                  if (onCancel != null)
                    TextButton(onPressed: onCancel, child: Text(s.cancel)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
