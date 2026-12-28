// ignore: one_member_abstracts // # ticket: POS-14
abstract interface class ProcessLifecyclePort {
  Future<void> triggerCrashAndRestart();
}
