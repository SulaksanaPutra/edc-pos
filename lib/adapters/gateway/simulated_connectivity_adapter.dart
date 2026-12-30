import 'dart:async';

import 'package:pos/ports/connectivity_port.dart';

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

  void setConnectivity(ConnectivityState next) {
    if (_state == next) {
      return;
    }
    _state = next;
    if (!_controller.isClosed) {
      _controller.add(next);
    }
  }

  void toggle() {
    final next = _state == ConnectivityState.online
        ? ConnectivityState.offline
        : ConnectivityState.online;
    setConnectivity(next);
  }

  @override
  Future<void> dispose() async {
    await _controller.close();
  }
}
