import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';
import 'package:flutter/material.dart';

/// Canonical Screen 03D Split-Tender Leg 2 Decline & Automatic Saga Compensation (`#63`).
class SplitCompensationScreen extends StatelessWidget {
  const SplitCompensationScreen({
    required this.leg1AmountMinor,
    required this.leg1RailLabel,
    required this.leg2DeclineReason,
    required this.leg1State,
    this.isCompensationFailed = false,
    this.onReturnToCart,
    super.key,
  });

  final int leg1AmountMinor;
  final String leg1RailLabel;
  final String leg2DeclineReason;
  final PaymentLegState leg1State;
  final bool isCompensationFailed;
  final VoidCallback? onReturnToCart;

  bool get _isRollbackCommitted => leg1State == PaymentLegState.reversed && !isCompensationFailed;

  String get _stateLabel {
    if (isCompensationFailed) {
      return 'Needs Review';
    }
    return switch (leg1State) {
      PaymentLegState.held => 'Hold Active',
      PaymentLegState.compensating => 'Refunding',
      PaymentLegState.reversed => 'Refunded',
      PaymentLegState.initiated ||
      PaymentLegState.inFlight ||
      PaymentLegState.unknownTimeout ||
      PaymentLegState.paid ||
      PaymentLegState.settled ||
      PaymentLegState.failed ||
      PaymentLegState.expired => leg1State.name.toUpperCase(),
    };
  }

  String get _declineMessage {
    final trimmedReason = leg2DeclineReason.trim();
    final statusMessage = isCompensationFailed
        ? 'Could not cancel automatically. Please ask a supervisor to review.'
        : _isRollbackCommitted
            ? 'The first payment hold has been released.'
            : 'Cancelling the first payment so the customer is not charged.';
    if (trimmedReason.isEmpty) {
      return statusMessage;
    }
    final reasonPrefix = trimmedReason.endsWith('.') ? trimmedReason : '$trimmedReason.';
    return '$reasonPrefix $statusMessage';
  }

  String get _cardSubtitle {
    if (isCompensationFailed) {
      return 'Unable to release hold automatically';
    }
    return _isRollbackCommitted ? 'Hold released' : 'Releasing card hold...';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _isRollbackCommitted,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: AegisSurfaceCard(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const Expanded(
                        child: Text(
                          'Split Payment Cancelled',
                          style: AegisTypography.titleMd,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DecoratedBox(
                        key: const ValueKey<String>('comp-state-badge'),
                        decoration: BoxDecoration(
                          color: _isRollbackCommitted
                              ? AegisColors.successContainer
                              : AegisColors.warningContainer,
                          borderRadius: AegisRadii.pillRadius,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AegisSpacing.sm,
                            vertical: AegisSpacing.xs,
                          ),
                          child: Text(
                            _stateLabel,
                            style: AegisTypography.labelSm.copyWith(
                              color: _isRollbackCommitted
                                  ? AegisColors.onSuccessContainer
                                  : AegisColors.onWarningContainer,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AegisSpacing.md),
                  AegisCalloutBanner(
                    key: const ValueKey<String>('comp-decline-banner'),
                    tone: AegisCalloutTone.warning,
                    title: 'Second Payment Declined',
                    message: _declineMessage,
                    isLiveRegion: true,
                  ),
                  const SizedBox(height: AegisSpacing.md),
                  AegisInsetContainer(
                    hasBorder: true,
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'First Payment · $leg1RailLabel',
                                style: AegisTypography.titleMd.copyWith(
                                  color: AegisColors.onSurface,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: AegisSpacing.xs),
                              Text(
                                _cardSubtitle,
                                style: AegisTypography.bodyMd.copyWith(
                                  color: AegisColors.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AegisSpacing.sm),
                        AegisCurrencyText(
                          key: const ValueKey<String>('comp-leg1-amount'),
                          amountMinor: leg1AmountMinor,
                          style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AegisSpacing.md),
                  AegisPrimaryButton(
                    key: const ValueKey<String>('comp-return-to-cart-btn'),
                    label: _isRollbackCommitted ? 'Return to Cart' : 'Releasing Payment...',
                    onPressed: _isRollbackCommitted ? onReturnToCart : null,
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
