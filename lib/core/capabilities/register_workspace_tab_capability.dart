import 'package:flutter/widgets.dart';
import 'package:pos/core/capabilities/pos_capability.dart';
import 'package:pos/core/capabilities/register_capability_context.dart';

abstract interface class RegisterWorkspaceTabCapability implements PosCapability {
  String label(RegisterCapabilityContext context);

  bool isVisible(RegisterCapabilityContext context);

  Widget buildWorkspace(BuildContext buildContext, RegisterCapabilityContext capabilityContext);
}
