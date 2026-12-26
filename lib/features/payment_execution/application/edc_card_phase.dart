/// Canonical Screen 03A EDC Card EMV/NFC execution phases (`#60`).
enum EdcCardPhase {
  waitingForCard,
  readingChip,
  authorizing,
  cardRemovedEarly,
  multiCardCollision,
  offlineQueued,
}
