import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/payment_strings.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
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

  String _stateLabel(PaymentStrings strings) {
    if (isCompensationFailed) {
      return strings.needsReview;
    }
    return switch (leg1State) {
      PaymentLegState.held => strings.holdActive,
      PaymentLegState.compensating => strings.refunding,
      PaymentLegState.reversed => strings.refunded,
      PaymentLegState.initiated ||
      PaymentLegState.inFlight ||
      PaymentLegState.unknownTimeout ||
      PaymentLegState.paid ||
      PaymentLegState.settled ||
      PaymentLegState.failed ||
      PaymentLegState.expired => strings.statusChecking,
    };
  }

  String _declineMessage(PaymentStrings strings) {
    final trimmedReason = leg2DeclineReason.trim();
    final statusMessage = isCompensationFailed
        ? strings.splitCancelFailed
        : _isRollbackCommitted
        ? strings.splitHoldReleased
        : strings.splitCancelling;
    if (trimmedReason.isEmpty) {
      return statusMessage;
    }
    final reasonPrefix = trimmedReason.endsWith('.') ? trimmedReason : '$trimmedReason.';
    return '$reasonPrefix $statusMessage';
  }

  String _cardSubtitle(PaymentStrings strings) {
    if (isCompensationFailed) {
      return strings.releaseFailed;
    }
    return _isRollbackCommitted ? strings.holdReleased : strings.releasingHold;
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.payment;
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
                      Expanded(
                        child: Text(
                          strings.splitCancelled,
                          style: PosTypography.titleMd,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      PosStatusPill(
                        key: const ValueKey<String>('comp-state-badge'),
                        label: _stateLabel(strings),
                        tone: _isRollbackCommitted ? StatusTone.ready : StatusTone.warning,
                        showDot: false,
                      ),
                    ],
                  ),
                  const SizedBox(height: Spacing.md),
                  PosCalloutBanner(
                    key: const ValueKey<String>('comp-decline-banner'),
                    tone: CalloutTone.warning,
                    title: strings.secondDeclined,
                    message: _declineMessage(strings),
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
                                strings.firstPayment(leg1RailLabel),
                                style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: Spacing.xs),
                              Text(
                                _cardSubtitle(strings),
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
                    label: _isRollbackCommitted ? strings.returnToCart : strings.releasingPayment,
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
