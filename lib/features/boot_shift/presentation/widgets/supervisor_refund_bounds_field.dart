part of 'supervisor_elevation_modal.dart';

String _labelForReason(BootShiftStrings strings, StructuredReasonCode code) {
  return switch (code) {
    StructuredReasonCode.defectiveProduct => strings.reasonDefective,
    StructuredReasonCode.customerCancellation => strings.reasonCancellation,
    StructuredReasonCode.duplicateCharge => strings.reasonDuplicate,
    StructuredReasonCode.fraudDispute => strings.reasonFraud,
    StructuredReasonCode.eodVarianceApproved => strings.reasonVariance,
    StructuredReasonCode.bootRecoveryDeferred => strings.reasonDeferred,
  };
}

class _PinStepSummary extends StatelessWidget {
  const _PinStepSummary({required this.selectedReason, required this.refundMinor});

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
              _labelForReason(context.strings.bootShift, reason),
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

class _RefundBoundsField extends StatelessWidget {
  const _RefundBoundsField({required this.bounds, required this.controller, this.errorText});

  final SupervisorRefundBounds bounds;
  final TextEditingController controller;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return PosTextField.currency(
      key: const ValueKey<String>('supervisor-refund-input'),
      controller: controller,
      labelText: context.strings.bootShift.refundField(
        IdrFormatter.format(bounds.maxRefundableMinor),
      ),
      errorText: errorText,
    );
  }
}
