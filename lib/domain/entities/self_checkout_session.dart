import 'package:aegistill_mpos/domain/enums/self_checkout_session_status.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

export 'package:aegistill_mpos/domain/enums/self_checkout_session_status.dart';

/// Immutable pure-Dart representation of an active customer self-checkout session.
@immutable
final class SelfCheckoutSession extends Equatable {
  const SelfCheckoutSession({
    required this.sessionId,
    required this.terminalId,
    required this.status,
    required this.createdAtServerMs,
    required this.expiresAtMonotonicMs,
    this.assistanceRequested = false,
    this.assistanceReason,
    this.resolvedBySupervisorId,
  });

  final String sessionId;
  final String terminalId;
  final SelfCheckoutSessionStatus status;
  final int createdAtServerMs;
  final int expiresAtMonotonicMs;
  final bool assistanceRequested;
  final String? assistanceReason;
  final String? resolvedBySupervisorId;

  SelfCheckoutSession copyWith({
    SelfCheckoutSessionStatus? status,
    bool? assistanceRequested,
    String? assistanceReason,
    bool clearAssistanceReason = false,
    String? resolvedBySupervisorId,
  }) {
    return SelfCheckoutSession(
      sessionId: sessionId,
      terminalId: terminalId,
      status: status ?? this.status,
      createdAtServerMs: createdAtServerMs,
      expiresAtMonotonicMs: expiresAtMonotonicMs,
      assistanceRequested: assistanceRequested ?? this.assistanceRequested,
      assistanceReason: clearAssistanceReason ? null : (assistanceReason ?? this.assistanceReason),
      resolvedBySupervisorId: resolvedBySupervisorId ?? this.resolvedBySupervisorId,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    sessionId,
    terminalId,
    status,
    createdAtServerMs,
    expiresAtMonotonicMs,
    assistanceRequested,
    assistanceReason,
    resolvedBySupervisorId,
  ];
}
