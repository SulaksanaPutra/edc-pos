enum PaymentLegState {
  initiated(wireValue: 'INITIATED', rank: 0),
  inFlight(wireValue: 'IN_FLIGHT', rank: 10),
  held(wireValue: 'HELD', rank: 20),
  unknownTimeout(wireValue: 'UNKNOWN_TIMEOUT', rank: 20),
  compensating(wireValue: 'COMPENSATING', rank: 40),
  paid(wireValue: 'PAID', rank: 50),
  settled(wireValue: 'SETTLED', rank: 100),
  reversed(wireValue: 'REVERSED', rank: 100),
  failed(wireValue: 'FAILED', rank: 100),
  expired(wireValue: 'EXPIRED', rank: 100);

  const PaymentLegState({required this.wireValue, required this.rank});

  final String wireValue;
  final int rank;

  bool get isTerminal => rank >= 100;

  bool get isCollected => this == PaymentLegState.held || this == PaymentLegState.paid;

  static PaymentLegState fromWireValue(String value) {
    return PaymentLegState.values.firstWhere(
      (entry) => entry.wireValue == value,
      orElse: () => throw ArgumentError.value(value, 'value', 'Unknown PaymentLegState'),
    );
  }
}
