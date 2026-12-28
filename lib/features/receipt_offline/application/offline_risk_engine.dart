import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:aegistill_mpos/features/receipt_offline/application/offline_queue_entry.dart';
import 'package:aegistill_mpos/features/receipt_offline/application/offline_queue_entry_status.dart';

class OfflineRiskEngine {
  const OfflineRiskEngine._();

  static const int maxPerTxnMinor = 500000;

  static const int maxAggregateExposureMinor = 2500000;

  static const int maxQueuedCount = 10;

  static const int maxOfflineTtlMs = 14400000;

  static bool isRailOfflineEligible(TenderType rail) {
    return switch (rail) {
      TenderType.edcCard || TenderType.cash => true,
      TenderType.qris || TenderType.ewallet || TenderType.loyaltyWallet => false,
    };
  }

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

  static OfflineQueueEntry quarantineDeclinedReplay(OfflineQueueEntry entry, String reason) {
    return entry.copyWith(status: OfflineQueueEntryStatus.declinedOnReplay, declineReason: reason);
  }
}
