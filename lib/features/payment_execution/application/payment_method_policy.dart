import 'package:pos/core/copy/strings/payment_strings.dart';
import 'package:pos/domain/enums/access_mode.dart';

final class PaymentMethodPolicy {
  const PaymentMethodPolicy({
    required this.accessMode,
    required this.allowCash,
    required this.allowSplitPayment,
    required this.showOrderNumberCaption,
  });

  factory PaymentMethodPolicy.fromAccessMode(AccessMode mode) {
    return switch (mode) {
      AccessMode.cashierAdmin => cashierAdmin,
      AccessMode.selfCheckout => selfCheckout,
      AccessMode.reseller => reseller,
    };
  }

  static const PaymentMethodPolicy cashierAdmin = PaymentMethodPolicy(
    accessMode: AccessMode.cashierAdmin,
    allowCash: true,
    allowSplitPayment: true,
    showOrderNumberCaption: true,
  );

  static const PaymentMethodPolicy selfCheckout = PaymentMethodPolicy(
    accessMode: AccessMode.selfCheckout,
    allowCash: false,
    allowSplitPayment: false,
    showOrderNumberCaption: false,
  );

  static const PaymentMethodPolicy reseller = PaymentMethodPolicy(
    accessMode: AccessMode.reseller,
    allowCash: false,
    allowSplitPayment: false,
    showOrderNumberCaption: true,
  );

  final AccessMode accessMode;
  final bool allowCash;
  final bool allowSplitPayment;
  final bool showOrderNumberCaption;

  String modalTitle(PaymentStrings strings) => switch (accessMode) {
    AccessMode.cashierAdmin || AccessMode.reseller => strings.choosePaymentMethod,
    AccessMode.selfCheckout => strings.selectPaymentMethod,
  };

  String edcCardTitle(PaymentStrings strings) => switch (accessMode) {
    AccessMode.cashierAdmin || AccessMode.reseller => strings.edcCardChipOrTap,
    AccessMode.selfCheckout => strings.card,
  };

  String qrisTitle(PaymentStrings strings) => switch (accessMode) {
    AccessMode.cashierAdmin || AccessMode.reseller => strings.dynamicQris,
    AccessMode.selfCheckout => 'QRIS',
  };

  String captionForOrder(PaymentStrings strings, String orderNumber) =>
      showOrderNumberCaption ? strings.orderCaption(orderNumber) : strings.totalToPay;
}
