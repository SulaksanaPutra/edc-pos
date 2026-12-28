// ignore: one_member_abstracts // # ticket: AEGIS-14
abstract interface class ProcessLifecyclePort {
  Future<void> triggerCrashAndRestart();
}
