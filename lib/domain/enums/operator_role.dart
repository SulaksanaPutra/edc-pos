enum OperatorRole {
  cashier('cashier'),
  seniorCashier('seniorCashier'),
  supervisor('supervisor');

  const OperatorRole(this.wireValue);

  final String wireValue;

  static OperatorRole fromWireValue(String value) {
    return switch (value) {
      'cashier' => OperatorRole.cashier,
      'seniorCashier' => OperatorRole.seniorCashier,
      'supervisor' => OperatorRole.supervisor,
      _ => throw ArgumentError.value(value, 'value', 'Unknown OperatorRole'),
    };
  }
}
