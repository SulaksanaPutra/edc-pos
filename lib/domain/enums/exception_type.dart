enum ExceptionType {
  lateQris('lateQris'),
  pendingAutoReversal('pendingAutoReversal'),
  declinedOfflineReplay('declinedOfflineReplay'),
  stuckCompensation('stuckCompensation'),
  eodMismatch('eodMismatch');

  const ExceptionType(this.wireValue);

  final String wireValue;

  static ExceptionType fromWireValue(String value) {
    return switch (value) {
      'lateQris' => ExceptionType.lateQris,
      'pendingAutoReversal' => ExceptionType.pendingAutoReversal,
      'declinedOfflineReplay' => ExceptionType.declinedOfflineReplay,
      'stuckCompensation' => ExceptionType.stuckCompensation,
      'eodMismatch' => ExceptionType.eodMismatch,
      _ => throw ArgumentError.value(value, 'value', 'Unknown ExceptionType'),
    };
  }
}
