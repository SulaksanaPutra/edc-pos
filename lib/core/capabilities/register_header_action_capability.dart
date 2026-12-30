import 'package:flutter/widgets.dart';
import 'package:pos/core/capabilities/pos_capability.dart';
import 'package:pos/core/capabilities/register_capability_context.dart';

abstract interface class RegisterHeaderActionCapability implements PosCapability {
  Key get buttonKey;

  IconData get icon;

  String label(RegisterCapabilityContext context);

  bool isVisible(RegisterCapabilityContext context);

  void onTrigger(BuildContext buildContext, RegisterCapabilityContext capabilityContext);
}
