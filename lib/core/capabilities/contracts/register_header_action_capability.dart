import 'package:flutter/widgets.dart';
import 'package:pos/core/capabilities/context/register_capability_context.dart';
import 'package:pos/core/capabilities/contracts/pos_capability.dart';

abstract interface class RegisterHeaderActionCapability implements PosCapability {
  Key get buttonKey;

  IconData get icon;

  String label(RegisterCapabilityContext context);

  bool isVisible(RegisterCapabilityContext context);

  void onTrigger(BuildContext buildContext, RegisterCapabilityContext capabilityContext);
}
