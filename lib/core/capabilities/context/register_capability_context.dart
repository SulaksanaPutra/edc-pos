import 'package:flutter/widgets.dart';
import 'package:pos/core/capabilities/context/register_cart_gateway.dart';
import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/domain/enums/access_mode.dart';

final class RegisterCapabilityContext {
  const RegisterCapabilityContext({
    required this.accessMode,
    required this.copy,
    required this.cartGateway,
    required this.isOnline,
    this.terminalId = 'POS-TERM-01',
    this.orderNumber = '',
    this.onCheckoutRequested,
    this.onOrderNumberConsumed,
  });

  final AccessMode accessMode;
  final PosCopy copy;
  final RegisterCartGateway cartGateway;
  final bool isOnline;
  final String terminalId;
  final String orderNumber;
  final VoidCallback? onCheckoutRequested;
  final VoidCallback? onOrderNumberConsumed;
}
