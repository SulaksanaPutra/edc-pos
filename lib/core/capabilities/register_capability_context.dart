import 'package:pos/core/capabilities/register_cart_gateway.dart';
import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/domain/enums/access_mode.dart';

final class RegisterCapabilityContext {
  const RegisterCapabilityContext({
    required this.accessMode,
    required this.copy,
    required this.cartGateway,
    required this.isOnline,
    this.canHoldOrders = true,
    this.canUseCustomKeypad = true,
  });

  final AccessMode accessMode;
  final PosCopy copy;
  final RegisterCartGateway cartGateway;
  final bool isOnline;
  final bool canHoldOrders;
  final bool canUseCustomKeypad;
}
