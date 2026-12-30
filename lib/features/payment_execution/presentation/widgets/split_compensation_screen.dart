import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_status_pill.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';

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
          child: PosSurfaceCard(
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
                          style: PosTypography.titleMd,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      PosStatusPill(
                        key: const ValueKey<String>('comp-state-badge'),
                        label: _stateLabel,
                        tone: _isRollbackCommitted ? StatusTone.ready : StatusTone.warning,
                        showDot: false,
                      ),
                    ],
                  ),
                  const SizedBox(height: Spacing.md),
                  PosCalloutBanner(
                    key: const ValueKey<String>('comp-decline-banner'),
                    tone: CalloutTone.warning,
                    title: 'Second Payment Declined',
                    message: _declineMessage,
                    isLiveRegion: true,
                  ),
                  const SizedBox(height: Spacing.md),
                  PosInsetContainer(
                    hasBorder: true,
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'First Payment · $leg1RailLabel',
                                style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: Spacing.xs),
                              Text(
                                _cardSubtitle,
                                style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: Spacing.sm),
                        PosCurrencyText(
                          key: const ValueKey<String>('comp-leg1-amount'),
                          amountMinor: leg1AmountMinor,
                          style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Spacing.md),
                  PosPrimaryButton(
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
