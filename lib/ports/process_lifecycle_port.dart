// Hexagonal port contract intentionally defines a single lifecycle crash trigger.
// ignore: one_member_abstracts
abstract interface class ProcessLifecyclePort {
  Future<void> triggerCrashAndRestart();
}
