import 'package:flutter/widgets.dart';
import 'package:pos/core/capabilities/pos_capability.dart';
import 'package:pos/core/capabilities/register_capability_context.dart';

abstract interface class CartHeaderActionCapability implements PosCapability {
  bool isVisible(RegisterCapabilityContext context);

  Widget buildTrigger(BuildContext buildContext, RegisterCapabilityContext capabilityContext);
}
