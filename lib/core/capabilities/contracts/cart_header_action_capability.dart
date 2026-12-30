import 'package:flutter/widgets.dart';
import 'package:pos/core/capabilities/context/register_capability_context.dart';
import 'package:pos/core/capabilities/contracts/pos_capability.dart';

abstract interface class CartHeaderActionCapability implements PosCapability {
  bool isVisible(RegisterCapabilityContext context);

  Widget buildTrigger(BuildContext buildContext, RegisterCapabilityContext capabilityContext);
}
