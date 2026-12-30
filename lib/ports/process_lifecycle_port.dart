abstract interface class ProcessLifecyclePort {
  Future<void> triggerCrashAndRestart();
}
