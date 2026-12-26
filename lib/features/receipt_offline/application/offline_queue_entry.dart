import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:aegistill_mpos/features/receipt_offline/application/offline_queue_entry_status.dart';

/// Immutable offline store-and-forward payment queue entry (`#65`).
class OfflineQueueEntry {
  const OfflineQueueEntry({
    required this.id,
    required this.orderId,
    required this.idempotencyKey,
    required this.tenderType,
    required this.amountMinor,
    required this.enqueuedMonotonicMs,
    required this.status,
    this.declineReason,
  });

  final String id;
  final String orderId;
  final String idempotencyKey;
  final TenderType tenderType;
  final int amountMinor;
  final int enqueuedMonotonicMs;
  final OfflineQueueEntryStatus status;
  final String? declineReason;

  OfflineQueueEntry copyWith({OfflineQueueEntryStatus? status, String? declineReason}) {
    return OfflineQueueEntry(
      id: id,
      orderId: orderId,
      idempotencyKey: idempotencyKey,
      tenderType: tenderType,
      amountMinor: amountMinor,
      enqueuedMonotonicMs: enqueuedMonotonicMs,
      status: status ?? this.status,
      declineReason: declineReason ?? this.declineReason,
    );
  }
}
