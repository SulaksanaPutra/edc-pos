import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
import 'package:uuid/uuid.dart';

enum IdempotencyStatus { allowed, coalesced, invalidKey, duplicateKey }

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

/// Enforces unique UUIDv7 idempotency keys and a monotonic single-flight
/// debounce window driven strictly by [DualClock.monotonicMs].
final class IdempotencyGuard {
  IdempotencyGuard({
    required DualClock clock,
    this.debounceWindowMs = defaultDebounceWindowMs,
    Uuid? uuid,
  }) : _clock = clock,
       _uuid = uuid ?? const Uuid();

  static const int defaultDebounceWindowMs = 750;

  static final RegExp _uuidV7Pattern = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  final DualClock _clock;
  final Uuid _uuid;
  final int debounceWindowMs;
  final Set<String> _usedKeys = <String>{};
  final Map<String, int> _lastAttemptMonotonicMs = <String, int>{};

  /// Returns true if [value] conforms to RFC 9562 UUIDv7 canonical format.
  static bool isValidUuidV7(String value) => _uuidV7Pattern.hasMatch(value);

  /// Evaluates a payment submission attempt for [intentScope].
  ///
  /// Coalesces repeated attempts within [debounceWindowMs] using
  /// [DualClock.monotonicMs] and rejects invalid or duplicate explicit keys.
  IdempotencyDecision evaluate({required String intentScope, String? explicitKey}) {
    final nowMs = _clock.monotonicMs;
    final lastAttemptMs = _lastAttemptMonotonicMs[intentScope];
    if (lastAttemptMs != null) {
      final elapsedMs = nowMs - lastAttemptMs;
      if (elapsedMs < debounceWindowMs) {
        return IdempotencyDecision.coalesced(remainingDebounceMs: debounceWindowMs - elapsedMs);
      }
    }

    final String resolvedKey;
    if (explicitKey != null) {
      if (!isValidUuidV7(explicitKey)) {
        return IdempotencyDecision.invalidKey(key: explicitKey);
      }
      if (_usedKeys.contains(explicitKey)) {
        return IdempotencyDecision.duplicateKey(key: explicitKey);
      }
      resolvedKey = explicitKey;
    } else {
      resolvedKey = _mintUniqueUuidV7();
    }

    _usedKeys.add(resolvedKey);
    _lastAttemptMonotonicMs[intentScope] = nowMs;
    return IdempotencyDecision.allowed(idempotencyKey: resolvedKey, recordedAtMonotonicMs: nowMs);
  }

  /// Returns whether [key] has already been registered by this guard.
  bool hasSeenKey(String key) => _usedKeys.contains(key);

  /// Clears the monotonic debounce marker for [intentScope] without forgetting
  /// previously issued idempotency keys.
  void clearScopeDebounce(String intentScope) {
    _lastAttemptMonotonicMs.remove(intentScope);
  }

  String _mintUniqueUuidV7() {
    var candidate = _uuid.v7();
    while (_usedKeys.contains(candidate)) {
      candidate = _uuid.v7();
    }
    return candidate;
  }
}
