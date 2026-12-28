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
    return AegisInsetContainer(
      key: const ValueKey<String>('supervisor-pin-summary'),
      hasBorder: true,
      padding: const EdgeInsets.symmetric(horizontal: AegisSpacing.md, vertical: AegisSpacing.sm),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AegisSpacing.md,
        runSpacing: AegisSpacing.xs,
        children: <Widget>[
          if (selectedReason case final reason?)
            Text(
              _labelForReason(reason),
              style: AegisTypography.labelLg.copyWith(color: AegisColors.onSurface),
            ),
          if (refundMinor case final amount?)
            AegisCurrencyText(
              amountMinor: amount,
              style: AegisTypography.labelLg.copyWith(color: AegisColors.onSurface),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AegisSpacing.xs,
          runSpacing: AegisSpacing.xs,
          children: <Widget>[
            const Text('Refund Amount (IDR)', style: AegisTypography.labelLg),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'Max ',
                  style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurfaceVariant),
                ),
                AegisCurrencyText(
                  amountMinor: bounds.maxRefundableMinor,
                  style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurfaceVariant),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: AegisSpacing.xs),
        TextField(
          key: const ValueKey<String>('supervisor-refund-input'),
          controller: controller,
          readOnly: true,
          keyboardType: TextInputType.none,
          enableInteractiveSelection: false,
          showCursor: false,
          scrollPadding: const EdgeInsets.only(bottom: 96),
          decoration: InputDecoration(
            prefixText: 'Rp ',
            errorText: errorText,
            border: const OutlineInputBorder(borderRadius: AegisRadii.controlRadius),
            isDense: true,
          ),
        ),
      ],
    );
  }
}
