import 'dart:async';

import 'package:aegistill_mpos/ports/process_lifecycle_port.dart';

/// Callback invoked when [StagingProcessLifecycleAdapter] simulates a hard crash
/// and cold restart in staging/test builds.
typedef ProcessRestartCallback = FutureOr<void> Function();

/// Staging [ProcessLifecyclePort] that simulates a hard crash and cold restart
/// without terminating the Dart test runner or staging Flutter engine.
///
/// Must never be transitively imported by `lib/main_production.dart` (SEC-01).
class StagingProcessLifecycleAdapter implements ProcessLifecyclePort {
  StagingProcessLifecycleAdapter({ProcessRestartCallback? onRestart}) : _onRestart = onRestart;

  final ProcessRestartCallback? _onRestart;
  int _restartCount = 0;
  final StreamController<int> _restartController = StreamController<int>.broadcast();

  /// Number of simulated hard crash / restart cycles triggered so far.
  int get restartCount => _restartCount;

  /// Broadcast stream emitting the incremented restart counter on each restart.
  Stream<int> get restartStream => _restartController.stream;

  @override
  Future<void> triggerCrashAndRestart() async {
    _restartCount += 1;
    final callback = _onRestart;
    if (callback != null) {
      await callback();
    }
    if (!_restartController.isClosed) {
      _restartController.add(_restartCount);
    }
  }

  /// Closes the restart stream controller.
  Future<void> dispose() async {
    await _restartController.close();
  }
}
