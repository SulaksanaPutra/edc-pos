import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/features/payment_execution/application/edc_cancel_status.dart';

class EdcPaymentActions extends StatelessWidget {
  const EdcPaymentActions({
    required this.cancelStatus,
    required this.onRetry,
    required this.isRetryEnabled,
    required this.onCancel,
    required this.onLeave,
    super.key,
  });

  final EdcCancelStatus cancelStatus;
  final VoidCallback? onRetry;
  final bool isRetryEnabled;
  final VoidCallback? onCancel;
  final VoidCallback? onLeave;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.payment;
    final isUnconfirmed = cancelStatus == EdcCancelStatus.unconfirmed;
    final canLeave = isUnconfirmed || cancelStatus == EdcCancelStatus.charged;
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : Motion.surfaceEnter,
      switchInCurve: Motion.surfaceEnterCurve,
      switchOutCurve: Motion.surfaceExitCurve,
      child: Column(
        key: ValueKey<String>('edc-actions-$canLeave-$isUnconfirmed'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (isUnconfirmed) ...<Widget>[
            PosPrimaryButton(
              key: const ValueKey<String>('edc-cancel-again-btn'),
              label: strings.cancelAgain,
              onPressed: onCancel,
            ),
            const SizedBox(height: Spacing.sm),
          ],
          if (onRetry != null) ...<Widget>[
            PosPrimaryButton(
              key: const ValueKey<String>('edc-idempotent-retry-btn'),
              label: strings.retryCardRead,
              onPressed: isRetryEnabled ? onRetry : null,
            ),
            const SizedBox(height: Spacing.sm),
          ],
          PosSecondaryButton(
            key: ValueKey<String>(canLeave ? 'edc-leave-btn' : 'edc-cancel-btn'),
            label: canLeave ? context.strings.common.backToRegister : strings.cancelTransaction,
            onPressed: canLeave ? onLeave : onCancel,
          ),
        ],
      ),
    );
  }
}
