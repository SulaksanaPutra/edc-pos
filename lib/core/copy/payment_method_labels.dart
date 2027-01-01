import 'package:pos/core/copy/strings/common_strings.dart';
import 'package:pos/domain/enums/payment_method_kind.dart';
import 'package:pos/domain/enums/tender_type.dart';

extension PaymentMethodLabels on CommonStrings {
  String paymentMethod(PaymentMethodKind method) => switch (method) {
    PaymentMethodKind.cash => cash,
    PaymentMethodKind.qris => qris,
    PaymentMethodKind.virtualAccount => virtualAccount,
    PaymentMethodKind.edcCard => edcCard,
    PaymentMethodKind.split => splitTender,
    PaymentMethodKind.nothingDue => nothingDue,
  };

  String tender(TenderType type) => paymentMethod(PaymentMethodKind.fromTender(type));
}
