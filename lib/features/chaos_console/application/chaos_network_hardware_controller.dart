import 'package:aegistill_mpos/features/chaos_console/application/chaos_telemetry_event.dart';

/// Staging-only controller for the 8 Network & Hardware chaos fault latches (`#83`).
class ChaosNetworkHardwareController {
  ChaosNetworkHardwareController();

  static const List<String> networkAndHardwareFaults = <String>[
    'chargeTimeout',
    'duplicateRetryRace',
    'outOfOrderPendingAfterPaid',
    'lateQrisWebhook',
    'earlyChipPull',
    'multiCardNfcClash',
    'jamPrinterPostApproval',
    'killAppBeforeEdcAck',
  ];

  final Set<String> _armedFaults = <String>{};
  final List<ChaosTelemetryEvent> _events = <ChaosTelemetryEvent>[];

  Set<String> get armedFaults => Set<String>.unmodifiable(_armedFaults);
  List<ChaosTelemetryEvent> get events => List<ChaosTelemetryEvent>.unmodifiable(_events);

  /// Arms or disarms one of the 8 Network/Hardware fault latches and logs telemetry.
  bool setFault({required String faultCode, required bool armed, required int monotonicMs}) {
    if (!networkAndHardwareFaults.contains(faultCode)) {
      return false;
    }
    if (armed) {
      _armedFaults.add(faultCode);
    } else {
      _armedFaults.remove(faultCode);
    }
    final channel = _channelFor(faultCode);
    _events.add(
      ChaosTelemetryEvent(
        channel: channel,
        faultCode: faultCode,
        message: armed ? 'Armed staging latch' : 'Disarmed staging latch',
        monotonicMs: monotonicMs,
      ),
    );
    return true;
  }

  bool isArmed(String faultCode) => _armedFaults.contains(faultCode);

  String _channelFor(String faultCode) {
    if (faultCode == 'earlyChipPull' ||
        faultCode == 'multiCardNfcClash' ||
        faultCode == 'jamPrinterPostApproval') {
      return 'HAL';
    }
    if (faultCode == 'killAppBeforeEdcAck') {
      return 'WAL';
    }
    return 'FSM';
  }
}
