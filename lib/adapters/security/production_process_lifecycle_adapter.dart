import 'package:flutter/services.dart';
import 'package:pos/ports/process_lifecycle_port.dart';

class ProductionProcessLifecycleAdapter implements ProcessLifecyclePort {
  const ProductionProcessLifecycleAdapter();

  @override
  Future<void> triggerCrashAndRestart() async {
    await SystemNavigator.pop();
  }
}
