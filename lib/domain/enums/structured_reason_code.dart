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
    return StructuredReasonCode.values.firstWhere(
      (entry) => entry.wireValue == value,
      orElse: () => throw ArgumentError.value(value, 'value', 'Unknown StructuredReasonCode'),
    );
  }
}
