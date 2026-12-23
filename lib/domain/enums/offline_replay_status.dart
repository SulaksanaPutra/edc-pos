enum OfflineReplayStatus {
  queued('queued'),
  syncing('syncing'),
  settled('settled'),
  declinedOnReplay('declinedOnReplay'),
  expired('expired');

  const OfflineReplayStatus(this.wireValue);

  final String wireValue;

  static OfflineReplayStatus fromWireValue(String value) {
    return switch (value) {
      'queued' => OfflineReplayStatus.queued,
      'syncing' => OfflineReplayStatus.syncing,
      'settled' => OfflineReplayStatus.settled,
      'declinedOnReplay' => OfflineReplayStatus.declinedOnReplay,
      'expired' => OfflineReplayStatus.expired,
      _ => throw ArgumentError.value(value, 'value', 'Unknown OfflineReplayStatus'),
    };
  }
}
