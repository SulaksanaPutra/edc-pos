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
    return switch (value) {
      'edcCard' => TenderType.edcCard,
      'qris' => TenderType.qris,
      'ewallet' => TenderType.ewallet,
      'loyaltyWallet' => TenderType.loyaltyWallet,
      'cash' => TenderType.cash,
      _ => throw ArgumentError.value(value, 'value', 'Unknown TenderType'),
    };
  }
}
