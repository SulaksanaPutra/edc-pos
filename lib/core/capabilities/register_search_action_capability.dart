import 'package:flutter/widgets.dart';
import 'package:pos/core/capabilities/register_capability_context.dart';

abstract interface class RegisterSearchActionCapability {
  String get id;

  bool isVisible(RegisterCapabilityContext context);

  void onTrigger(BuildContext buildContext, RegisterCapabilityContext capabilityContext);
}
