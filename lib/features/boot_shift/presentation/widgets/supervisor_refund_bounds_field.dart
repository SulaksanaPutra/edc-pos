part of 'supervisor_elevation_modal.dart';

String _labelForReason(StructuredReasonCode code) {
  return switch (code) {
    StructuredReasonCode.defectiveProduct => 'Defective Product',
    StructuredReasonCode.customerCancellation => 'Customer Cancellation',
    StructuredReasonCode.duplicateCharge => 'Duplicate Charge',
    StructuredReasonCode.fraudDispute => 'Fraud Dispute',
    StructuredReasonCode.eodVarianceApproved => 'EOD Variance Approved',
    StructuredReasonCode.bootRecoveryDeferred => 'Boot Recovery Deferred',
  };
}

class _PinStepSummary extends StatelessWidget {
  const _PinStepSummary({required this.selectedReason, required this.refundMinor});

  final StructuredReasonCode? selectedReason;
  final int? refundMinor;

  @override
  Widget build(BuildContext context) {
    return InsetContainer(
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
              _labelForReason(reason),
              style: PosTypography.labelLg.copyWith(color: PosColors.onSurface),
            ),
          if (refundMinor case final amount?)
            CurrencyText(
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
    return TextField(
      key: const ValueKey<String>('supervisor-refund-input'),
      controller: controller,
      readOnly: true,
      keyboardType: TextInputType.none,
      enableInteractiveSelection: false,
      showCursor: false,
      scrollPadding: const EdgeInsets.only(bottom: 96),
      decoration: InputDecoration(
        labelText: 'Refund amount (IDR)',
        helperText: 'Max ${IdrFormatter.format(bounds.maxRefundableMinor)}',
        helperStyle: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
        prefixText: 'Rp ',
        errorText: errorText,
        border: const OutlineInputBorder(borderRadius: Radii.controlRadius),
      ),
    );
  }
}
