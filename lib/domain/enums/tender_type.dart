enum TenderType {
  edcCard('edcCard'),
  qris('qris'),
  ewallet('ewallet'),
  loyaltyWallet('loyaltyWallet'),
  cash('cash');

  const TenderType(this.wireValue);

  final String wireValue;

  bool get isOfflineEligible => this == TenderType.cash || this == TenderType.edcCard;

  static TenderType fromWireValue(String value) {
    return TenderType.values.firstWhere(
      (entry) => entry.wireValue == value,
      orElse: () => throw ArgumentError.value(value, 'value', 'Unknown TenderType'),
    );
  }
}
