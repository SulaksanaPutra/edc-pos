import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_record.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_scope.dart';
import 'package:pos/features/boot_shift/application/pin_lockout_policy.dart';
import 'package:pos/features/boot_shift/application/pin_lockout_tier.dart';

final class PinAttemptLog {
  final Map<PinAttemptScope, PinAttemptRecord> _records = <PinAttemptScope, PinAttemptRecord>{};

  PinAttemptRecord read(PinAttemptScope scope) => _records[scope] ?? const PinAttemptRecord();

  void save(PinAttemptScope scope, PinAttemptRecord record) => _records[scope] = record;

  void clear(PinAttemptScope scope) => _records.remove(scope);

  PinAttemptRecord recordFailure(PinAttemptScope scope, {required int nowMonotonicMs}) {
    final failures = read(scope).failures + 1;
    final waitMs = PinLockoutPolicy.durationMsForTier(PinLockoutPolicy.tierForFailures(failures));
    final record = PinAttemptRecord(
      failures: failures,
      lockedUntilMonotonicMs: waitMs == null || waitMs == 0 ? null : nowMonotonicMs + waitMs,
    );
    save(scope, record);
    return record;
  }

  Notice? check(
    PinAttemptScope scope, {
    required int nowMonotonicMs,
    required bool Function() isCorrect,
  }) {
    final notice = waitNotice(scope, nowMonotonicMs: nowMonotonicMs);
    if (notice != null) {
      return notice;
    }
    if (isCorrect()) {
      clear(scope);
      return null;
    }
    final record = recordFailure(scope, nowMonotonicMs: nowMonotonicMs);
    return waitNotice(scope, nowMonotonicMs: nowMonotonicMs) ??
        Notice(NoticeCode.pinAttemptFailed, count: record.failures);
  }

  Notice? waitNotice(PinAttemptScope scope, {required int nowMonotonicMs}) {
    final lockedUntilMs = read(scope).lockedUntilMonotonicMs;
    return switch (activeTier(scope, nowMonotonicMs: nowMonotonicMs)) {
      PinLockoutTier.hardLockdown => const Notice(NoticeCode.pinLockedOut),
      PinLockoutTier.cooldown30s || PinLockoutTier.lockout5m when lockedUntilMs != null => Notice(
        NoticeCode.pinTryLater,
        count: ((lockedUntilMs - nowMonotonicMs) / 1000).ceil(),
      ),
      PinLockoutTier.cooldown30s ||
      PinLockoutTier.lockout5m ||
      PinLockoutTier.unlocked ||
      PinLockoutTier.inlineWarning => null,
    };
  }

  PinLockoutTier activeTier(PinAttemptScope scope, {required int nowMonotonicMs}) {
    final record = read(scope);
    final tier = PinLockoutPolicy.tierForFailures(record.failures);
    final lockedUntilMs = record.lockedUntilMonotonicMs;
    return switch (tier) {
      PinLockoutTier.hardLockdown => tier,
      PinLockoutTier.cooldown30s || PinLockoutTier.lockout5m =>
        lockedUntilMs != null && lockedUntilMs > nowMonotonicMs ? tier : PinLockoutTier.unlocked,
      PinLockoutTier.unlocked || PinLockoutTier.inlineWarning => PinLockoutTier.unlocked,
    };
  }
}
