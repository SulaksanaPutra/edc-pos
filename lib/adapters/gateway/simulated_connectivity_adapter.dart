import 'dart:async';

import 'package:aegistill_mpos/ports/connectivity_port.dart';

/// Deterministic staging [ConnectivityPort] allowing tests and the Chaos Panel
/// to toggle online/offline states without touching host networking.
///
/// Must never be transitively imported by `lib/main_production.dart` (SEC-01).
class SimulatedConnectivityAdapter implements ConnectivityPort {
  SimulatedConnectivityAdapter({ConnectivityState initialState = ConnectivityState.online})
    : _state = initialState;

  ConnectivityState _state;
  final StreamController<ConnectivityState> _controller =
      StreamController<ConnectivityState>.broadcast();

  @override
  Stream<ConnectivityState> get statusStream => _controller.stream;

  @override
  Future<ConnectivityState> currentStatus() async => _state;

  /// Updates the simulated connectivity state and broadcasts on change.
  void setConnectivity(ConnectivityState next) {
    if (_state == next) {
      return;
    }
    _state = next;
    if (!_controller.isClosed) {
      _controller.add(next);
    }
  }

  /// Convenience toggle between online and offline states.
  void toggle() {
    final next = _state == ConnectivityState.online
        ? ConnectivityState.offline
        : ConnectivityState.online;
    setConnectivity(next);
  }

  /// Closes the status broadcast stream.
  Future<void> dispose() async {
    await _controller.close();
  }
}
