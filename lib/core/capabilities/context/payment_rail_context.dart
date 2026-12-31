import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/core/copy/strings/common_strings.dart';
import 'package:pos/core/copy/strings/payment_strings.dart';
import 'package:pos/domain/enums/access_mode.dart';

final class PaymentRailContext {
  const PaymentRailContext({
    required this.accessMode,
    required this.copy,
    required this.commonStrings,
    required this.paymentStrings,
    required this.isOnline,
    required this.isEdcConnected,
    required this.isOfflineCapReached,
  });

  final AccessMode accessMode;
  final PosCopy copy;
  final CommonStrings commonStrings;
  final PaymentStrings paymentStrings;
  final bool isOnline;
  final bool isEdcConnected;
  final bool isOfflineCapReached;
}
