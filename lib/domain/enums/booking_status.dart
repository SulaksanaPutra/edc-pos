enum BookingStatus {
  pendingPayment('pending_payment'),
  depositPaid('deposit_paid'),
  paid('paid'),
  checkedIn('checked_in'),
  cancelled('cancelled'),
  expired('expired');

  const BookingStatus(this.wireValue);

  final String wireValue;

  bool get canCheckIn =>
      this == BookingStatus.pendingPayment ||
      this == BookingStatus.depositPaid ||
      this == BookingStatus.paid;

  static BookingStatus fromWireValue(String value) {
    final normalized = value.trim().toLowerCase();
    for (final status in BookingStatus.values) {
      if (status.wireValue == normalized) {
        return status;
      }
    }
    throw FormatException('Unknown BookingStatus: $value');
  }
}
