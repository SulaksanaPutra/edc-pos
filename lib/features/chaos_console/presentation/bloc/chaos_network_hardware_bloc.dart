import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/features/chaos_console/application/chaos_telemetry_event.dart';
import 'package:pos/features/chaos_console/presentation/bloc/chaos_network_hardware_event.dart';
import 'package:pos/features/chaos_console/presentation/bloc/chaos_network_hardware_state.dart';

export 'package:pos/features/chaos_console/presentation/bloc/chaos_network_hardware_event.dart';
export 'package:pos/features/chaos_console/presentation/bloc/chaos_network_hardware_state.dart';

class ChaosNetworkHardwareBloc extends Bloc<ChaosNetworkHardwareEvent, ChaosNetworkHardwareState> {
  ChaosNetworkHardwareBloc() : super(const ChaosNetworkHardwareState()) {
    on<ChaosNetworkFaultSet>(_onFaultSet);
  }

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

  void _onFaultSet(ChaosNetworkFaultSet event, Emitter<ChaosNetworkHardwareState> emit) {
    if (!networkAndHardwareFaults.contains(event.faultCode)) {
      return;
    }
    final nextFaults = Set<String>.from(state.armedFaults);
    if (event.armed) {
      nextFaults.add(event.faultCode);
    } else {
      nextFaults.remove(event.faultCode);
    }
    final nextEvents = List<ChaosTelemetryEvent>.from(state.events)
      ..add(
        ChaosTelemetryEvent(
          channel: _channelFor(event.faultCode),
          faultCode: event.faultCode,
          message: event.armed ? 'Armed staging latch' : 'Disarmed staging latch',
          monotonicMs: event.monotonicMs,
        ),
      );
    emit(
      ChaosNetworkHardwareState(
        armedFaults: Set<String>.unmodifiable(nextFaults),
        events: List<ChaosTelemetryEvent>.unmodifiable(nextEvents),
      ),
    );
  }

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
