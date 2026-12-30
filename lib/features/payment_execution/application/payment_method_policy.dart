import 'package:pos/domain/enums/access_mode.dart';

final class PaymentMethodPolicy {
  const PaymentMethodPolicy({
    required this.allowCash,
    required this.allowSplitPayment,
    required this.showOrderNumberCaption,
    required this.modalTitle,
    required this.edcCardTitle,
    required this.qrisTitle,
  });

  factory PaymentMethodPolicy.fromAccessMode(AccessMode mode) {
    return switch (mode) {
      AccessMode.cashierAdmin => cashierAdmin,
      AccessMode.selfCheckout => selfCheckout,
    };
  }

  static const PaymentMethodPolicy cashierAdmin = PaymentMethodPolicy(
    allowCash: true,
    allowSplitPayment: true,
    showOrderNumberCaption: true,
    modalTitle: 'Choose Payment Method',
    edcCardTitle: 'EDC Card (Chip or Tap)',
    qrisTitle: 'Dynamic QRIS',
  );

  static const PaymentMethodPolicy selfCheckout = PaymentMethodPolicy(
    allowCash: false,
    allowSplitPayment: false,
    showOrderNumberCaption: false,
    modalTitle: 'Select Payment Method',
    edcCardTitle: 'Card',
    qrisTitle: 'QRIS',
  );

  final bool allowCash;
  final bool allowSplitPayment;
  final bool showOrderNumberCaption;
  final String modalTitle;
  final String edcCardTitle;
  final String qrisTitle;

  String captionForOrder(String orderNumber) =>
      showOrderNumberCaption ? 'ORDER $orderNumber' : 'TOTAL TO PAY';
}
