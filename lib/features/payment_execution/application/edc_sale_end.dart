import 'package:pos/ports/edc_driver_port.dart';

bool endsEdcSale(EdcTerminalPhase phase) => switch (phase) {
  EdcTerminalPhase.approved ||
  EdcTerminalPhase.declined ||
  EdcTerminalPhase.earlyChipPull ||
  EdcTerminalPhase.nfcClash => true,
  EdcTerminalPhase.idle ||
  EdcTerminalPhase.waitingForCard ||
  EdcTerminalPhase.readingChip ||
  EdcTerminalPhase.authorizing ||
  EdcTerminalPhase.disconnected => false,
};
