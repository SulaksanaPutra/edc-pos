/// Lifecycle status of an offline store-and-forward queue entry (`#65`).
enum OfflineQueueEntryStatus { queued, replaying, settled, declinedOnReplay, expired }
