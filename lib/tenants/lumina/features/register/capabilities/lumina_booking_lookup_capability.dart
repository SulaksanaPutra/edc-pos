import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/capabilities/context/register_capability_context.dart';
import 'package:pos/core/capabilities/contracts/register_header_action_capability.dart';
import 'package:pos/tenants/lumina/features/register/presentation/widgets/lumina_appointment_lookup_modal.dart';

final class LuminaAppointmentLookupCapability implements RegisterHeaderActionCapability {
  const LuminaAppointmentLookupCapability();

  @override
  String get id => 'lumina_appointment_lookup';

  @override
  Key get buttonKey => const ValueKey<String>('cap-header-lumina_appointment_lookup');

  @override
  IconData get icon => LucideIcons.calendarHeart;

  @override
  String label(RegisterCapabilityContext context) => context.copy.bookingNoun;

  @override
  bool isVisible(RegisterCapabilityContext context) => true;

  @override
  void onTrigger(BuildContext buildContext, RegisterCapabilityContext capabilityContext) {
    unawaited(
      LuminaAppointmentLookupModal.show(
        context: buildContext,
        cartGateway: capabilityContext.cartGateway,
      ),
    );
  }
}
