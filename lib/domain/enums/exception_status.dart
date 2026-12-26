enum ExceptionStatus {
  open('open'),
  attached('attached'),
  refunded('refunded'),
  resolved('resolved');

  const ExceptionStatus(this.wireValue);

  final String wireValue;

  static ExceptionStatus fromWireValue(String value) {
    return ExceptionStatus.values.firstWhere(
      (entry) => entry.wireValue == value,
      orElse: () => throw ArgumentError.value(value, 'value', 'Unknown ExceptionStatus'),
    );
  }
}
