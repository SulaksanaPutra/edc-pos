import 'package:flutter/widgets.dart';
import 'package:pos/core/capabilities/context/register_capability_context.dart';
import 'package:pos/core/capabilities/contracts/register_workspace_tab_capability.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/features/register/presentation/widgets/custom_amount_keypad_pane.dart';

final class CustomKeypadCapability implements RegisterWorkspaceTabCapability {
  const CustomKeypadCapability();

  @override
  String get id => 'custom_keypad';

  @override
  Set<AccessMode> get allowedAccessModes => const <AccessMode>{AccessMode.cashierAdmin};

  @override
  String label(RegisterCapabilityContext context) => context.copy.keypadTabLabel;

  @override
  bool isVisible(RegisterCapabilityContext context) => !context.accessMode.isSelfCheckout;

  @override
  Widget buildWorkspace(BuildContext buildContext, RegisterCapabilityContext capabilityContext) {
    return const CustomAmountKeypadPane();
  }
}
