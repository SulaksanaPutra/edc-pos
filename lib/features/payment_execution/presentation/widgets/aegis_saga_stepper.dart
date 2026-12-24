import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/domain/entities/payment_leg.dart';
import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:flutter/material.dart';

/// Responsive multi-leg saga progress stepper (`#59`).
///
/// Horizontal capsules on tablet (`>= 900dp`) and stacked full-width capsules
/// on handheld (`< 900dp`).
class AegisSagaStepper extends StatelessWidget {
  const AegisSagaStepper({required this.legs, required this.activeLegIndex, super.key});

  final List<PaymentLeg> legs;
  final int activeLegIndex;

  String _tenderLabel(TenderType type) {
    return switch (type) {
      TenderType.cash => 'Cash',
      TenderType.qris => 'QRIS',
      TenderType.edcCard => 'EDC Card',
      TenderType.loyaltyWallet => 'Loyalty',
      TenderType.ewallet => 'E-Wallet',
    };
  }

  String _statusLabel(PaymentLegState state) {
    return switch (state) {
      PaymentLegState.initiated => 'Pending',
      PaymentLegState.inFlight => 'Authorizing',
      PaymentLegState.held => 'Held',
      PaymentLegState.unknownTimeout => 'Checking',
      PaymentLegState.compensating => 'Reversing',
      PaymentLegState.paid => 'Paid',
      PaymentLegState.settled => 'Settled',
      PaymentLegState.reversed => 'Reversed',
      PaymentLegState.failed => 'Declined',
      PaymentLegState.expired => 'Expired',
    };
  }

  Color _borderColor(PaymentLegState state, bool isActive) {
    return switch (state) {
      PaymentLegState.paid || PaymentLegState.settled => AegisColors.success,
      PaymentLegState.failed || PaymentLegState.expired => AegisColors.error,
      PaymentLegState.unknownTimeout || PaymentLegState.compensating => AegisColors.warning,
      PaymentLegState.initiated ||
      PaymentLegState.inFlight ||
      PaymentLegState.held ||
      PaymentLegState.reversed => isActive ? AegisColors.primary : AegisColors.outlineVariant,
    };
  }

  @override
  Widget build(BuildContext context) {
    if (legs.isEmpty) {
      return const SizedBox.shrink();
    }
    final isTablet = MediaQuery.sizeOf(context).width >= AegisSpacing.tabletBreakpoint;

    Widget buildCapsule(int index) {
      final leg = legs[index];
      final isActive = index == activeLegIndex;
      return Container(
        key: ValueKey<String>('saga-step-capsule-$index'),
        padding: const EdgeInsets.symmetric(horizontal: AegisSpacing.md, vertical: AegisSpacing.sm),
        decoration: BoxDecoration(
          color: AegisColors.surfaceContainer,
          borderRadius: AegisRadii.cardRadius,
          border: Border.all(color: _borderColor(leg.fsmState, isActive), width: isActive ? 2 : 1),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Leg ${index + 1} · ${_tenderLabel(leg.tenderType)} · ${_statusLabel(leg.fsmState)}',
                style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AegisSpacing.xs),
            AegisCurrencyText(
              amountMinor: leg.amountMinor,
              style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
            ),
          ],
        ),
      );
    }

    if (isTablet) {
      return Row(
        children: <Widget>[
          for (var i = 0; i < legs.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: AegisSpacing.sm),
            Expanded(child: buildCapsule(i)),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < legs.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: AegisSpacing.xs),
          buildCapsule(i),
        ],
      ],
    );
  }
}
