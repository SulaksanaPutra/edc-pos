enum OfflineReplayStatus {
  queued('queued'),
  syncing('syncing'),
  settled('settled'),
  declinedOnReplay('declinedOnReplay'),
  expired('expired');

  const OfflineReplayStatus(this.wireValue);

  final String wireValue;

  static OfflineReplayStatus fromWireValue(String value) {
    return OfflineReplayStatus.values.firstWhere(
      (entry) => entry.wireValue == value,
      orElse: () => throw ArgumentError.value(value, 'value', 'Unknown OfflineReplayStatus'),
    );
  }
}
