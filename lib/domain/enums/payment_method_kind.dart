import 'package:pos/domain/enums/tender_type.dart';

enum PaymentMethodKind {
  cash('Cash'),
  qris('QRIS'),
  virtualAccount('Virtual Account'),
  edcCard('EDC Card'),
  split('Split Tender');

  const PaymentMethodKind(this.wireLabel);

  factory PaymentMethodKind.fromTender(TenderType tender) => switch (tender) {
    TenderType.cash => PaymentMethodKind.cash,
    TenderType.qris => PaymentMethodKind.qris,
    TenderType.virtualAccount => PaymentMethodKind.virtualAccount,
    TenderType.edcCard => PaymentMethodKind.edcCard,
  };

  final String wireLabel;
}
