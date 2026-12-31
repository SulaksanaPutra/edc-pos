import 'package:flutter/material.dart';
import 'package:pos/core/copy/payment_method_labels.dart';
import 'package:pos/core/copy/strings/payment_strings.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/pos_responsive_scaffold.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';

class SagaStepper extends StatelessWidget {
  const SagaStepper({required this.legs, required this.activeLegIndex, super.key});

  final List<PaymentLeg> legs;
  final int activeLegIndex;

  String _statusLabel(PaymentStrings strings, PaymentLegState state) {
    return switch (state) {
      PaymentLegState.initiated => strings.statusPending,
      PaymentLegState.inFlight => strings.statusAuthorizing,
      PaymentLegState.held => strings.statusHeld,
      PaymentLegState.unknownTimeout => strings.statusChecking,
      PaymentLegState.compensating => strings.statusReversing,
      PaymentLegState.paid => strings.statusPaid,
      PaymentLegState.settled => strings.statusSettled,
      PaymentLegState.reversed => strings.statusReversed,
      PaymentLegState.failed => strings.statusDeclined,
      PaymentLegState.expired => strings.statusExpired,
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
    final strings = context.strings.payment;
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    strings.paymentNumber(index + 1, context.strings.common.tender(leg.tenderType)),
                    style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
                  ),
                  Text(
                    _statusLabel(strings, leg.fsmState),
                    style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
                  ),
                ],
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
