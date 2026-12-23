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

  static PaymentLegState fromWireValue(String value) {
    return switch (value) {
      'INITIATED' => PaymentLegState.initiated,
      'IN_FLIGHT' => PaymentLegState.inFlight,
      'HELD' => PaymentLegState.held,
      'UNKNOWN_TIMEOUT' => PaymentLegState.unknownTimeout,
      'COMPENSATING' => PaymentLegState.compensating,
      'PAID' => PaymentLegState.paid,
      'SETTLED' => PaymentLegState.settled,
      'REVERSED' => PaymentLegState.reversed,
      'FAILED' => PaymentLegState.failed,
      'EXPIRED' => PaymentLegState.expired,
      _ => throw ArgumentError.value(value, 'value', 'Unknown PaymentLegState'),
    };
  }
}
