import 'package:aegistill_mpos/features/boot_shift/application/pin_lockout_tier.dart';
import 'package:equatable/equatable.dart';

/// Immutable state for the unified monotonic PIN lockout controller (01D).
final class PinLockoutState extends Equatable {
  const PinLockoutState({
    this.consecutiveFailures = 0,
    this.tier = PinLockoutTier.unlocked,
    this.lockoutUntilMonotonicMs,
    this.remainingMs = 0,
    this.inlineWarning,
    this.overrideError,
    this.lastClearedBySupervisorId,
    this.lastClearedNonce,
    this.shakeKey = 0,
    this.usedNonces = const <String>{},
  });

  final int consecutiveFailures;
  final PinLockoutTier tier;

  /// Monotonic deadline (`DualClock.monotonicMs`) for temporary 30s / 5m lockouts.
  /// Always `null` when unlocked, inline warning, or permanent Hard Lockdown.
  final int? lockoutUntilMonotonicMs;

  /// Remaining milliseconds derived strictly from `DualClock.monotonicMs`.
  final int remainingMs;

  /// Inline warning text shown beneath `AegisPinDots` on failures 1-3.
  final String? inlineWarning;

  /// Validation/replay error surfaced when a Supervisor Override QR is rejected.
  final String? overrideError;

  final String? lastClearedBySupervisorId;
  final String? lastClearedNonce;
  final int shakeKey;
  final Set<String> usedNonces;

  bool get isKeypadLocked =>
      tier == PinLockoutTier.cooldown30s ||
      tier == PinLockoutTier.lockout5m ||
      tier == PinLockoutTier.hardLockdown;

  bool get isHardLockdown => tier == PinLockoutTier.hardLockdown;

  bool get isTemporaryLockout =>
      tier == PinLockoutTier.cooldown30s || tier == PinLockoutTier.lockout5m;

  PinLockoutState copyWith({
    int? consecutiveFailures,
    PinLockoutTier? tier,
    int? lockoutUntilMonotonicMs,
    bool clearLockoutUntil = false,
    int? remainingMs,
    String? inlineWarning,
    bool clearInlineWarning = false,
    String? overrideError,
    bool clearOverrideError = false,
    String? lastClearedBySupervisorId,
    String? lastClearedNonce,
    int? shakeKey,
    Set<String>? usedNonces,
  }) {
    return PinLockoutState(
      consecutiveFailures: consecutiveFailures ?? this.consecutiveFailures,
      tier: tier ?? this.tier,
      lockoutUntilMonotonicMs: clearLockoutUntil
          ? null
          : (lockoutUntilMonotonicMs ?? this.lockoutUntilMonotonicMs),
      remainingMs: remainingMs ?? this.remainingMs,
      inlineWarning: clearInlineWarning ? null : (inlineWarning ?? this.inlineWarning),
      overrideError: clearOverrideError ? null : (overrideError ?? this.overrideError),
      lastClearedBySupervisorId: lastClearedBySupervisorId ?? this.lastClearedBySupervisorId,
      lastClearedNonce: lastClearedNonce ?? this.lastClearedNonce,
      shakeKey: shakeKey ?? this.shakeKey,
      usedNonces: usedNonces ?? this.usedNonces,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    consecutiveFailures,
    tier,
    lockoutUntilMonotonicMs,
    remainingMs,
    inlineWarning,
    overrideError,
    lastClearedBySupervisorId,
    lastClearedNonce,
    shakeKey,
    usedNonces,
  ];
}
