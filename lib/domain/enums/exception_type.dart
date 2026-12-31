enum ExceptionType {
  lateQris('lateQris'),
  pendingAutoReversal('pendingAutoReversal'),
  declinedOfflineReplay('declinedOfflineReplay'),
  stuckCompensation('stuckCompensation'),
  eodMismatch('eodMismatch'),
  chargedAfterCancel('chargedAfterCancel');

  const ExceptionType(this.wireValue);

  final String wireValue;

  static ExceptionType fromWireValue(String value) {
    return ExceptionType.values.firstWhere(
      (entry) => entry.wireValue == value,
      orElse: () => throw ArgumentError.value(value, 'value', 'Unknown ExceptionType'),
    );
  }
}
