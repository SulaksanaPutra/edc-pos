import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/capabilities/register_capability_context.dart';
import 'package:pos/core/capabilities/register_header_action_capability.dart';
import 'package:pos/tenants/salon_booking/custom/salon_appointment_lookup_modal.dart';

final class SalonAppointmentLookupCapability implements RegisterHeaderActionCapability {
  const SalonAppointmentLookupCapability();

  @override
  String get id => 'salon_appointment_lookup';

  @override
  Key get buttonKey => const ValueKey<String>('cap-header-salon_appointment_lookup');

  @override
  IconData get icon => LucideIcons.calendarHeart;

  @override
  String label(RegisterCapabilityContext context) => context.copy.bookingNoun;

  @override
  bool isVisible(RegisterCapabilityContext context) => true;

  @override
  void onTrigger(BuildContext buildContext, RegisterCapabilityContext capabilityContext) {
    unawaited(
      SalonAppointmentLookupModal.show(
        context: buildContext,
        cartGateway: capabilityContext.cartGateway,
      ),
    );
  }
}
