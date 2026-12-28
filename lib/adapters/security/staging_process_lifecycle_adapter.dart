import 'dart:async';

import 'package:aegistill_mpos/ports/process_lifecycle_port.dart';

typedef ProcessRestartCallback = FutureOr<void> Function();

class StagingProcessLifecycleAdapter implements ProcessLifecyclePort {
  StagingProcessLifecycleAdapter({ProcessRestartCallback? onRestart}) : _onRestart = onRestart;

  final ProcessRestartCallback? _onRestart;
  int _restartCount = 0;
  final StreamController<int> _restartController = StreamController<int>.broadcast();

  int get restartCount => _restartCount;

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

  Future<void> dispose() async {
    await _restartController.close();
  }
}
