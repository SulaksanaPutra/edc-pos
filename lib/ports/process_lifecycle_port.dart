// Hexagonal port contract intentionally defines a single lifecycle crash trigger.
// ignore: one_member_abstracts // # ticket: AEGIS-14
abstract interface class ProcessLifecyclePort {
  Future<void> triggerCrashAndRestart();
}
