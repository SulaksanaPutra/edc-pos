import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:aegistill_mpos/features/receipt_offline/application/offline_queue_entry.dart';
import 'package:aegistill_mpos/features/receipt_offline/application/offline_queue_entry_status.dart';
import 'package:aegistill_mpos/features/receipt_offline/application/offline_risk_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('OfflineRiskEngine enforces all 5 hard offline risk caps', () {
    expect(
      OfflineRiskEngine.evaluateEligibility(
        rail: TenderType.qris,
        amountMinor: 50000,
        entries: const <OfflineQueueEntry>[],
        nowMonotonicMs: 1000,
      ),
      'ERR_OFFLINE_RAIL_UNSUPPORTED',
    );
    expect(
      OfflineRiskEngine.evaluateEligibility(
        rail: TenderType.edcCard,
        amountMinor: 500001,
        entries: const <OfflineQueueEntry>[],
        nowMonotonicMs: 1000,
      ),
      'ERR_OFFLINE_PER_TXN_CAP',
    );

    final tenEntries = List<OfflineQueueEntry>.generate(
      10,
      (i) => OfflineQueueEntry(
        id: 'off-$i',
        orderId: 'ord-$i',
        idempotencyKey: 'idem-$i',
        tenderType: TenderType.edcCard,
        amountMinor: 100000,
        enqueuedMonotonicMs: 1000 + i * 100,
        status: OfflineQueueEntryStatus.queued,
      ),
    );
    expect(
      OfflineRiskEngine.evaluateEligibility(
        rail: TenderType.edcCard,
        amountMinor: 50000,
        entries: tenEntries,
        nowMonotonicMs: 5000,
      ),
      'ERR_OFFLINE_COUNT_CAP',
    );

    final highExposure = List<OfflineQueueEntry>.generate(
      5,
      (i) => OfflineQueueEntry(
        id: 'exp-$i',
        orderId: 'ord-exp-$i',
        idempotencyKey: 'idem-exp-$i',
        tenderType: TenderType.edcCard,
        amountMinor: 480000,
        enqueuedMonotonicMs: 1000 + i * 100,
        status: OfflineQueueEntryStatus.queued,
      ),
    );
    expect(
      OfflineRiskEngine.evaluateEligibility(
        rail: TenderType.edcCard,
        amountMinor: 200000,
        entries: highExposure,
        nowMonotonicMs: 5000,
      ),
      'ERR_OFFLINE_EXPOSURE_CAP',
    );
  });

  test('OfflineRiskEngine expires 4h stale entries, replays FIFO, and quarantines declines', () {
    final entries = <OfflineQueueEntry>[
      const OfflineQueueEntry(
        id: 'off-2',
        orderId: 'ord-2',
        idempotencyKey: 'idem-2',
        tenderType: TenderType.edcCard,
        amountMinor: 100000,
        enqueuedMonotonicMs: 5000,
        status: OfflineQueueEntryStatus.queued,
      ),
      const OfflineQueueEntry(
        id: 'off-1',
        orderId: 'ord-1',
        idempotencyKey: 'idem-1',
        tenderType: TenderType.edcCard,
        amountMinor: 100000,
        enqueuedMonotonicMs: 1000,
        status: OfflineQueueEntryStatus.queued,
      ),
    ];

    final next = OfflineRiskEngine.selectNextFifoEntry(entries);
    expect(next?.id, 'off-1');
    expect(next?.idempotencyKey, 'idem-1');

    final quarantined = OfflineRiskEngine.quarantineDeclinedReplay(entries.first, 'HOST_DECLINED');
    expect(quarantined.status, OfflineQueueEntryStatus.declinedOnReplay);
    expect(quarantined.declineReason, 'HOST_DECLINED');

    final expired = OfflineRiskEngine.expireStaleEntries(
      entries,
      1000 + OfflineRiskEngine.maxOfflineTtlMs,
    );
    expect(expired[1].status, OfflineQueueEntryStatus.expired);
    expect(expired[0].status, OfflineQueueEntryStatus.queued);
  });
}
