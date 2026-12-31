enum TransactionStatus {
  unsettled('Unsettled'),
  settled('Settled'),
  partiallyRefunded('Partially Refunded'),
  voided('Voided');

  const TransactionStatus(this.keyLabel);

  final String keyLabel;
}
