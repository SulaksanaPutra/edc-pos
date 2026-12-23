enum ExceptionStatus {
  open('open'),
  attached('attached'),
  refunded('refunded'),
  resolved('resolved');

  const ExceptionStatus(this.wireValue);

  final String wireValue;

  static ExceptionStatus fromWireValue(String value) {
    return switch (value) {
      'open' => ExceptionStatus.open,
      'attached' => ExceptionStatus.attached,
      'refunded' => ExceptionStatus.refunded,
      'resolved' => ExceptionStatus.resolved,
      _ => throw ArgumentError.value(value, 'value', 'Unknown ExceptionStatus'),
    };
  }
}
