enum OperatorRole {
  staff('staff'),
  supervisor('supervisor'),
  guest('guest'),
  reseller('reseller');

  const OperatorRole(this.wireValue);

  final String wireValue;

  static OperatorRole fromWireValue(String value) {
    return OperatorRole.values.firstWhere(
      (entry) => entry.wireValue == value,
      orElse: () => throw ArgumentError.value(value, 'value', 'Unknown OperatorRole'),
    );
  }
}
