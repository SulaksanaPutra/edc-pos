import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/pos_responsive_scaffold.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';

class SagaStepper extends StatelessWidget {
  const SagaStepper({required this.legs, required this.activeLegIndex, super.key});

  final List<PaymentLeg> legs;
  final int activeLegIndex;

  String _tenderLabel(TenderType type) {
    return switch (type) {
      TenderType.cash => 'Cash',
      TenderType.qris => 'QRIS',
      TenderType.virtualAccount => 'Virtual Account',
      TenderType.edcCard => 'EDC Card',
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
      PaymentLegState.paid || PaymentLegState.settled => PosColors.success,
      PaymentLegState.failed || PaymentLegState.expired => PosColors.error,
      PaymentLegState.unknownTimeout || PaymentLegState.compensating => PosColors.warning,
      PaymentLegState.initiated ||
      PaymentLegState.inFlight ||
      PaymentLegState.held ||
      PaymentLegState.reversed => isActive ? PosColors.primary : PosColors.outlineVariant,
    };
  }

  @override
  Widget build(BuildContext context) {
    if (legs.isEmpty) {
      return const SizedBox.shrink();
    }
    final isTablet = PosResponsiveScaffold.isTabletWidth(MediaQuery.sizeOf(context).width);

    Widget buildCapsule(int index) {
      final leg = legs[index];
      final isActive = index == activeLegIndex;
      return Container(
        key: ValueKey<String>('saga-step-capsule-$index'),
        padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.sm),
        decoration: BoxDecoration(
          color: PosColors.surfaceContainer,
          borderRadius: Radii.cardRadius,
          border: Border.all(color: _borderColor(leg.fsmState, isActive), width: isActive ? 2 : 1),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Leg ${index + 1} · ${_tenderLabel(leg.tenderType)} · ${_statusLabel(leg.fsmState)}',
                style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: Spacing.xs),
            PosCurrencyText(
              amountMinor: leg.amountMinor.minor,
              style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
            ),
          ],
        ),
      );
    }

    if (isTablet) {
      return Row(
        children: <Widget>[
          for (var i = 0; i < legs.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: Spacing.sm),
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
          if (i > 0) const SizedBox(height: Spacing.xs),
          buildCapsule(i),
        ],
      ],
    );
  }
}
