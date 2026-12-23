import 'package:aegistill_mpos/domain/fsm/idempotency_status.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// Immutable decision returned by `IdempotencyGuard.evaluate`.
@immutable
final class IdempotencyDecision extends Equatable {
  const IdempotencyDecision._({
    required this.status,
    this.idempotencyKey,
    this.recordedAtMonotonicMs,
    this.remainingDebounceMs,
  });

  const IdempotencyDecision.allowed({
    required String idempotencyKey,
    required int recordedAtMonotonicMs,
  }) : this._(
         status: IdempotencyStatus.allowed,
         idempotencyKey: idempotencyKey,
         recordedAtMonotonicMs: recordedAtMonotonicMs,
       );

  const IdempotencyDecision.coalesced({required int remainingDebounceMs})
    : this._(status: IdempotencyStatus.coalesced, remainingDebounceMs: remainingDebounceMs);

  const IdempotencyDecision.invalidKey({required String key})
    : this._(status: IdempotencyStatus.invalidKey, idempotencyKey: key);

  const IdempotencyDecision.duplicateKey({required String key})
    : this._(status: IdempotencyStatus.duplicateKey, idempotencyKey: key);

  final IdempotencyStatus status;
  final String? idempotencyKey;
  final int? recordedAtMonotonicMs;
  final int? remainingDebounceMs;

  bool get isAllowed => status == IdempotencyStatus.allowed;

  @override
  List<Object?> get props => <Object?>[
    status,
    idempotencyKey,
    recordedAtMonotonicMs,
    remainingDebounceMs,
  ];
}
