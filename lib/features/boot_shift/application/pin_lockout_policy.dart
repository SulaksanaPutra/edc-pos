import 'package:aegistill_mpos/domain/ledger/sha256_hasher.dart';
import 'package:aegistill_mpos/features/boot_shift/application/override_verification_result.dart';
import 'package:aegistill_mpos/features/boot_shift/application/pin_lockout_tier.dart';
import 'package:aegistill_mpos/features/boot_shift/application/supervisor_override_payload.dart';

/// Pure ADR-0004 monotonic lockout ladder & cryptographic Override QR verifier.
///
/// Never calls `DateTime.now()` (FIN-06). All durations are pure integer
/// milliseconds relative to `DualClock.monotonicMs`.
abstract final class PinLockoutPolicy {
  static const int inlineWarningMaxFailures = 3;
  static const int cooldown30sFailureThreshold = 4;
  static const int lockout5mMinFailures = 5;
  static const int lockout5mMaxFailures = 7;
  static const int hardLockdownThreshold = 8;

  static const int cooldown30sDurationMs = 30 * 1000;
  static const int lockout5mDurationMs = 5 * 60 * 1000;

  static const String payloadPrefix = 'aegistill-override:v1:';

  /// Maps a consecutive failure count to its canonical ADR-0004 tier.
  static PinLockoutTier tierForFailures(int consecutiveFailures) {
    if (consecutiveFailures <= 0) {
      return PinLockoutTier.unlocked;
    }
    if (consecutiveFailures <= inlineWarningMaxFailures) {
      return PinLockoutTier.inlineWarning;
    }
    if (consecutiveFailures == cooldown30sFailureThreshold) {
      return PinLockoutTier.cooldown30s;
    }
    if (consecutiveFailures <= lockout5mMaxFailures) {
      return PinLockoutTier.lockout5m;
    }
    return PinLockoutTier.hardLockdown;
  }

  /// Returns the lockout duration in monotonic milliseconds for [tier],
  /// or `0` for unlocked/inlineWarning, or `null` for permanent Hard Lockdown.
  static int? durationMsForTier(PinLockoutTier tier) {
    return switch (tier) {
      PinLockoutTier.unlocked => 0,
      PinLockoutTier.inlineWarning => 0,
      PinLockoutTier.cooldown30s => cooldown30sDurationMs,
      PinLockoutTier.lockout5m => lockout5mDurationMs,
      PinLockoutTier.hardLockdown => null,
    };
  }

  /// Inline warning text displayed beneath `AegisPinDots` for failures 1-3.
  static String? inlineWarningForFailures(int consecutiveFailures) {
    if (consecutiveFailures <= 0 || consecutiveFailures > inlineWarningMaxFailures) {
      return null;
    }
    final remainingBeforeCooldown = cooldown30sFailureThreshold - consecutiveFailures;
    final attemptWord = remainingBeforeCooldown == 1 ? 'attempt' : 'attempts';
    return 'Incorrect PIN ($consecutiveFailures/$hardLockdownThreshold). '
        '$remainingBeforeCooldown $attemptWord before 30s cooldown.';
  }

  /// Computes the canonical SHA-256 signature for a Supervisor Override QR payload.
  static String signOverride({
    required String signingSecret,
    required String terminalId,
    required String supervisorId,
    required String nonce,
    required int issuedAtServerMs,
  }) {
    final canonical = '$signingSecret|$terminalId|$supervisorId|$nonce|$issuedAtServerMs';
    return Sha256Hasher.digestHex(canonical);
  }

  /// Formats a signed Supervisor Override QR payload string suitable for `02G`.
  static String buildSignedPayload({
    required String signingSecret,
    required String terminalId,
    required String supervisorId,
    required String nonce,
    required int issuedAtServerMs,
  }) {
    final sig = signOverride(
      signingSecret: signingSecret,
      terminalId: terminalId,
      supervisorId: supervisorId,
      nonce: nonce,
      issuedAtServerMs: issuedAtServerMs,
    );
    return '$payloadPrefix$terminalId:$supervisorId:$nonce:$issuedAtServerMs:$sig';
  }

  /// Parses and cryptographically verifies a single-use Supervisor Override QR.
  static OverrideVerificationResult verifySignedPayload({
    required String rawPayload,
    required String expectedTerminalId,
    required String signingSecret,
    required Set<String> usedNonces,
  }) {
    final trimmed = rawPayload.trim();
    if (!trimmed.startsWith(payloadPrefix)) {
      return const OverrideVerificationResult(
        isValid: false,
        failureReason: 'Unrecognized Supervisor Override QR format.',
      );
    }

    final body = trimmed.substring(payloadPrefix.length);
    final parts = body.split(':');
    if (parts.length != 5) {
      return const OverrideVerificationResult(
        isValid: false,
        failureReason: 'Malformed Supervisor Override QR payload.',
      );
    }

    final terminalId = parts[0].trim();
    final supervisorId = parts[1].trim();
    final nonce = parts[2].trim();
    final issuedAtServerMs = int.tryParse(parts[3].trim());
    final providedSig = parts[4].trim().toLowerCase();

    if (terminalId.isEmpty ||
        supervisorId.isEmpty ||
        nonce.isEmpty ||
        issuedAtServerMs == null ||
        providedSig.length != 64) {
      return const OverrideVerificationResult(
        isValid: false,
        failureReason: 'Incomplete Supervisor Override QR fields.',
      );
    }

    if (terminalId != expectedTerminalId) {
      return const OverrideVerificationResult(
        isValid: false,
        failureReason: 'Override QR is bound to a different terminal.',
      );
    }

    if (usedNonces.contains(nonce)) {
      return const OverrideVerificationResult(
        isValid: false,
        failureReason: 'Override QR nonce was already used (replay rejected).',
      );
    }

    final expectedSig = signOverride(
      signingSecret: signingSecret,
      terminalId: terminalId,
      supervisorId: supervisorId,
      nonce: nonce,
      issuedAtServerMs: issuedAtServerMs,
    );

    if (!_constantTimeEquals(providedSig, expectedSig)) {
      return const OverrideVerificationResult(
        isValid: false,
        failureReason: 'Invalid Supervisor Override QR cryptographic signature.',
      );
    }

    return OverrideVerificationResult(
      isValid: true,
      payload: SupervisorOverridePayload(
        terminalId: terminalId,
        supervisorId: supervisorId,
        nonce: nonce,
        issuedAtServerMs: issuedAtServerMs,
        signatureHex: providedSig,
      ),
    );
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) {
      return false;
    }
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
