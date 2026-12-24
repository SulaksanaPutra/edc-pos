import 'package:aegistill_mpos/domain/entities/payment_leg.dart';
import 'package:aegistill_mpos/features/boot_shift/application/boot_recovery_phase.dart';
import 'package:equatable/equatable.dart';

/// Immutable state for Screen 01C Boot Recovery modal (`#53`).
final class BootRecoveryState extends Equatable {
  const BootRecoveryState({
    required this.terminalId,
    this.phase = BootRecoveryPhase.idle,
    this.unresolvedLegs = const <PaymentLeg>[],
    this.resolvedCount = 0,
    this.elapsedMonotonicMs = 0,
    this.bypassThresholdMs = defaultBypassThresholdMs,
    this.statusMessage = 'Scanning local WAL for unresolved payments.',
    this.errorMessage,
    this.deferredExceptionId,
  });

  static const int defaultBypassThresholdMs = 15000;

  final String terminalId;
  final BootRecoveryPhase phase;
  final List<PaymentLeg> unresolvedLegs;
  final int resolvedCount;
  final int elapsedMonotonicMs;
  final int bypassThresholdMs;
  final String statusMessage;
  final String? errorMessage;
  final String? deferredExceptionId;

  bool get hasUnresolvedLegs => unresolvedLegs.isNotEmpty;

  PaymentLeg? get activeLeg => unresolvedLegs.isEmpty ? null : unresolvedLegs.first;

  bool get isBlockingBoot =>
      phase == BootRecoveryPhase.unresolved ||
      phase == BootRecoveryPhase.inquiring ||
      phase == BootRecoveryPhase.inquiryFailed;

  bool get canAcknowledge =>
      phase == BootRecoveryPhase.resolved || phase == BootRecoveryPhase.bypassed;

  bool get canBypass =>
      elapsedMonotonicMs >= bypassThresholdMs &&
      (phase == BootRecoveryPhase.unresolved ||
          phase == BootRecoveryPhase.inquiring ||
          phase == BootRecoveryPhase.inquiryFailed);

  int get bypassRemainingSeconds {
    final remainingMs = bypassThresholdMs - elapsedMonotonicMs;
    if (remainingMs <= 0) {
      return 0;
    }
    return (remainingMs + 999) ~/ 1000;
  }

  BootRecoveryState copyWith({
    BootRecoveryPhase? phase,
    List<PaymentLeg>? unresolvedLegs,
    int? resolvedCount,
    int? elapsedMonotonicMs,
    int? bypassThresholdMs,
    String? statusMessage,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? deferredExceptionId,
  }) {
    return BootRecoveryState(
      terminalId: terminalId,
      phase: phase ?? this.phase,
      unresolvedLegs: unresolvedLegs ?? this.unresolvedLegs,
      resolvedCount: resolvedCount ?? this.resolvedCount,
      elapsedMonotonicMs: elapsedMonotonicMs ?? this.elapsedMonotonicMs,
      bypassThresholdMs: bypassThresholdMs ?? this.bypassThresholdMs,
      statusMessage: statusMessage ?? this.statusMessage,
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      deferredExceptionId: deferredExceptionId ?? this.deferredExceptionId,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    terminalId,
    phase,
    unresolvedLegs,
    resolvedCount,
    elapsedMonotonicMs,
    bypassThresholdMs,
    statusMessage,
    errorMessage,
    deferredExceptionId,
  ];
}
