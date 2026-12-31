import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/boot_shift/application/boot_recovery_phase.dart';

final class BootRecoveryState extends Equatable {
  const BootRecoveryState({
    required this.terminalId,
    this.phase = BootRecoveryPhase.idle,
    this.unresolvedLegs = const <PaymentLeg>[],
    this.resolvedCount = 0,
    this.elapsedMonotonicMs = 0,
    this.bypassThresholdMs = defaultBypassThresholdMs,
    this.statusMessage = const Notice(NoticeCode.recoveryScanning),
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
  final Notice statusMessage;
  final Notice? errorMessage;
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
    Notice? statusMessage,
    Notice? errorMessage,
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
