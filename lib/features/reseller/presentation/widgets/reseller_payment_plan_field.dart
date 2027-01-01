import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_segmented_control.dart';
import 'package:pos/core/ui/primitives/pos_smooth_step_switcher.dart';
import 'package:pos/domain/enums/reseller_payment_plan.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/reseller/application/reseller_booking_draft.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_amount_row.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_part_amount_field.dart';

class ResellerPaymentPlanField extends StatelessWidget {
  const ResellerPaymentPlanField({
    required this.total,
    required this.draft,
    required this.canPayLater,
    required this.enabled,
    required this.onPlanSelected,
    required this.onPartAmountChanged,
    super.key,
  });

  final Money total;
  final ResellerBookingDraft draft;
  final bool canPayLater;
  final bool enabled;
  final ValueChanged<ResellerPaymentPlan> onPlanSelected;
  final ValueChanged<Money> onPartAmountChanged;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.reseller;
    final dueNow = draft.dueNow(total);
    final isPartial = draft.paymentPlan == ResellerPaymentPlan.partial;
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
            selectedValue: draft.paymentPlan,
            onChanged: onPlanSelected,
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
        PosSmoothStepSwitcher(
          slide: false,
          child: isPartial
              ? Padding(
                  key: const ValueKey<String>('reseller-pay-part'),
                  padding: EdgeInsets.only(top: Spacing.xs, bottom: Spacing.sm),
                  child: ResellerPartAmountField(
                    amount: dueNow,
                    total: total,
                    enabled: enabled,
                    onChanged: onPartAmountChanged,
                  ),
                )
              : ResellerAmountRow(
                  key: const ValueKey<String>('reseller-pay-now'),
                  label: strings.payNow,
                  amountMinor: dueNow.minor,
                ),
        ),
        if (draft.isAmountValidFor(total))
          ResellerAmountRow(
            key: const ValueKey<String>('reseller-pay-at-check-in'),
            label: strings.payAtCheckIn,
            amountMinor: (total - dueNow).minor,
          ),
      ],
    );
  }
}
