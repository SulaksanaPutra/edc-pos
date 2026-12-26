abstract interface class DualClock {
  int get serverSyncedMs;
  int get monotonicMs;
  int get clockDriftMs;
  void syncServerTime(int serverEpochMs);
}
