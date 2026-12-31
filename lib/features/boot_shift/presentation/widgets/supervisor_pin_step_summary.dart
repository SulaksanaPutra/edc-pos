import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/features/boot_shift/presentation/widgets/supervisor_reason_label.dart';

class SupervisorPinStepSummary extends StatelessWidget {
  const SupervisorPinStepSummary({
    required this.selectedReason,
    required this.refundMinor,
    super.key,
  });

  final StructuredReasonCode? selectedReason;
  final int? refundMinor;

  @override
  Widget build(BuildContext context) {
    return PosInsetContainer(
      key: const ValueKey<String>('supervisor-pin-summary'),
      hasBorder: true,
      padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.sm),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: Spacing.md,
        runSpacing: Spacing.xs,
        children: <Widget>[
          if (selectedReason case final reason?)
            Text(
              supervisorReasonLabel(context.strings.bootShift, reason),
              style: PosTypography.labelLg.copyWith(color: PosColors.onSurface),
            ),
          if (refundMinor case final amount?)
            PosCurrencyText(
              amountMinor: amount,
              style: PosTypography.labelLg.copyWith(color: PosColors.onSurface),
            ),
        ],
      ),
    );
  }
}
