import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_segmented_control.dart';
import 'package:pos/domain/enums/reseller_payment_plan.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_amount_row.dart';

class ResellerPaymentPlanField extends StatelessWidget {
  const ResellerPaymentPlanField({
    required this.total,
    required this.plan,
    required this.canPayLater,
    required this.onChanged,
    super.key,
  });

  final Money total;
  final ResellerPaymentPlan plan;
  final bool canPayLater;
  final ValueChanged<ResellerPaymentPlan> onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.reseller;
    final dueNow = plan.dueNow(total);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          strings.payment,
          style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
        ),
        SizedBox(height: Spacing.xs),
        if (canPayLater)
          PosSegmentedControl<ResellerPaymentPlan>(
            key: const ValueKey<String>('reseller-payment-plan'),
            semanticLabel: strings.payment,
            selectedValue: plan,
            onChanged: onChanged,
            options: <SegmentOption<ResellerPaymentPlan>>[
              for (final option in ResellerPaymentPlan.values)
                SegmentOption<ResellerPaymentPlan>(
                  value: option,
                  label: strings.paymentPlan(option),
                  itemKey: ValueKey<String>('reseller-plan-${option.wireValue}'),
                ),
            ],
          )
        else
          Text(
            strings.couponNeedsFullPayment,
            key: const ValueKey<String>('reseller-plan-coupon-note'),
            style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
          ),
        SizedBox(height: Spacing.sm),
        ResellerAmountRow(
          key: const ValueKey<String>('reseller-pay-now'),
          label: strings.payNow,
          amountMinor: dueNow.minor,
        ),
        ResellerAmountRow(
          key: const ValueKey<String>('reseller-pay-at-check-in'),
          label: strings.payAtCheckIn,
          amountMinor: (total - dueNow).minor,
        ),
      ],
    );
  }
}
