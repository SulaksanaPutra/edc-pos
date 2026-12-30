import 'package:flutter/widgets.dart';
import 'package:pos/core/capabilities/register_capability_context.dart';

abstract interface class CartFooterActionCapability {
  String get id;

  bool isVisible(RegisterCapabilityContext context);

  Widget buildAction(BuildContext buildContext, RegisterCapabilityContext capabilityContext);
}
