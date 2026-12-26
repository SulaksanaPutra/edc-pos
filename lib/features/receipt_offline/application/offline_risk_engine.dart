import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:aegistill_mpos/features/receipt_offline/application/offline_queue_entry.dart';
import 'package:aegistill_mpos/features/receipt_offline/application/offline_queue_entry_status.dart';

/// Pure-Dart 5-cap offline store-and-forward risk engine & FIFO replay selector (`#65`).
class OfflineRiskEngine {
  const OfflineRiskEngine._();

  /// Cap 1: Max single offline transaction = Rp 500.000.
  static const int maxPerTxnMinor = 500000;

  /// Cap 2: Max aggregate offline exposure = Rp 2.500.000.
  static const int maxAggregateExposureMinor = 2500000;

  /// Cap 3: Max queued offline transactions = 10.
  static const int maxQueuedCount = 10;

  /// Cap 4: Max offline TTL = 4 hours (monotonic milliseconds).
  static const int maxOfflineTtlMs = 14400000;

  /// Cap 5: Only EDC Card and Cash are eligible offline; online rails are hard-blocked.
  static bool isRailOfflineEligible(TenderType rail) {
    return switch (rail) {
      TenderType.edcCard || TenderType.cash => true,
      TenderType.qris || TenderType.ewallet || TenderType.loyaltyWallet => false,
    };
  }

  /// Active queued exposure sum in integer IDR minor units.
  static int activeExposureMinor(List<OfflineQueueEntry> entries) {
    var total = 0;
    for (final entry in entries) {
      if (entry.status == OfflineQueueEntryStatus.queued ||
          entry.status == OfflineQueueEntryStatus.replaying) {
        total += entry.amountMinor;
      }
    }
    return total;
  }

  /// Active queued transaction count.
  static int activeCount(List<OfflineQueueEntry> entries) {
    var count = 0;
    for (final entry in entries) {
      if (entry.status == OfflineQueueEntryStatus.queued ||
          entry.status == OfflineQueueEntryStatus.replaying) {
        count++;
      }
    }
    return count;
  }

  /// Evaluates all 5 offline caps. Returns `null` if eligible, or an error code string.
  static String? evaluateEligibility({
    required TenderType rail,
    required int amountMinor,
    required List<OfflineQueueEntry> entries,
    required int nowMonotonicMs,
  }) {
    if (!isRailOfflineEligible(rail)) {
      return 'ERR_OFFLINE_RAIL_UNSUPPORTED';
    }
    if (amountMinor <= 0) {
      return 'ERR_OFFLINE_INVALID_AMOUNT';
    }
    if (amountMinor > maxPerTxnMinor) {
      return 'ERR_OFFLINE_PER_TXN_CAP';
    }
    final liveEntries = expireStaleEntries(entries, nowMonotonicMs);
    if (activeCount(liveEntries) >= maxQueuedCount) {
      return 'ERR_OFFLINE_COUNT_CAP';
    }
    if (activeExposureMinor(liveEntries) + amountMinor > maxAggregateExposureMinor) {
      return 'ERR_OFFLINE_EXPOSURE_CAP';
    }
    return null;
  }

  /// Transitions stale queued entries older than 4h monotonic TTL to `expired`.
  static List<OfflineQueueEntry> expireStaleEntries(
    List<OfflineQueueEntry> entries,
    int nowMonotonicMs,
  ) {
    return <OfflineQueueEntry>[
      for (final entry in entries)
        if (entry.status == OfflineQueueEntryStatus.queued &&
            nowMonotonicMs - entry.enqueuedMonotonicMs >= maxOfflineTtlMs)
          entry.copyWith(status: OfflineQueueEntryStatus.expired)
        else
          entry,
    ];
  }

  /// Selects the next FIFO entry to replay preserving original UUIDv7 `idempotencyKey`.
  static OfflineQueueEntry? selectNextFifoEntry(List<OfflineQueueEntry> entries) {
    OfflineQueueEntry? earliest;
    for (final entry in entries) {
      if (entry.status != OfflineQueueEntryStatus.queued) {
        continue;
      }
      if (earliest == null || entry.enqueuedMonotonicMs < earliest.enqueuedMonotonicMs) {
        earliest = entry;
      }
    }
    return earliest;
  }

  /// Quarantines a host-rejected replay into `declinedOnReplay`.
  static OfflineQueueEntry quarantineDeclinedReplay(OfflineQueueEntry entry, String reason) {
    return entry.copyWith(status: OfflineQueueEntryStatus.declinedOnReplay, declineReason: reason);
  }
}
