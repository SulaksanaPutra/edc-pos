import 'package:pos/domain/enums/tender_type.dart';

enum PaymentMethodKind {
  cash('Cash'),
  qris('QRIS'),
  virtualAccount('Virtual Account'),
  edcCard('EDC Card'),
  split('Split Tender'),
  nothingDue('No Payment Due');

  const PaymentMethodKind(this.wireValue);

  factory PaymentMethodKind.fromTender(TenderType tender) => switch (tender) {
    TenderType.cash => PaymentMethodKind.cash,
    TenderType.qris => PaymentMethodKind.qris,
    TenderType.virtualAccount => PaymentMethodKind.virtualAccount,
    TenderType.edcCard => PaymentMethodKind.edcCard,
  };

  final String wireValue;

  static PaymentMethodKind fromWireValue(String value) {
    return PaymentMethodKind.values.firstWhere(
      (entry) => entry.wireValue == value,
      orElse: () => throw ArgumentError.value(value, 'value', 'Unknown PaymentMethodKind'),
    );
  }
}
