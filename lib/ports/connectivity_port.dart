enum ConnectivityState { online, offline }

abstract interface class ConnectivityPort {
  Stream<ConnectivityState> get statusStream;
  Future<ConnectivityState> currentStatus();
  Future<void> dispose();
}
