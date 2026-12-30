import 'package:flutter/widgets.dart';
import 'package:pos/core/capabilities/context/register_capability_context.dart';
import 'package:pos/core/capabilities/contracts/pos_capability.dart';

abstract interface class RegisterWorkspaceTabCapability implements PosCapability {
  String label(RegisterCapabilityContext context);

  bool isVisible(RegisterCapabilityContext context);

  Widget buildWorkspace(BuildContext buildContext, RegisterCapabilityContext capabilityContext);
}
