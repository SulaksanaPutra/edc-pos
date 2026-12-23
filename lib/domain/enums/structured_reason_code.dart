enum StructuredReasonCode {
  defectiveProduct('DEFECTIVE_PRODUCT'),
  customerCancellation('CUSTOMER_CANCELLATION'),
  duplicateCharge('DUPLICATE_CHARGE'),
  fraudDispute('FRAUD_DISPUTE'),
  eodVarianceApproved('EOD_VARIANCE_APPROVED'),
  bootRecoveryDeferred('BOOT_RECOVERY_DEFERRED');

  const StructuredReasonCode(this.wireValue);

  final String wireValue;

  static StructuredReasonCode fromWireValue(String value) {
    return switch (value) {
      'DEFECTIVE_PRODUCT' => StructuredReasonCode.defectiveProduct,
      'CUSTOMER_CANCELLATION' => StructuredReasonCode.customerCancellation,
      'DUPLICATE_CHARGE' => StructuredReasonCode.duplicateCharge,
      'FRAUD_DISPUTE' => StructuredReasonCode.fraudDispute,
      'EOD_VARIANCE_APPROVED' => StructuredReasonCode.eodVarianceApproved,
      'BOOT_RECOVERY_DEFERRED' => StructuredReasonCode.bootRecoveryDeferred,
      _ => throw ArgumentError.value(value, 'value', 'Unknown StructuredReasonCode'),
    };
  }
}
