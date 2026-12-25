import 'package:equatable/equatable.dart';

/// Verified Supervisor Override QR payload parsed from `02G` scanner mode.
final class SupervisorOverridePayload extends Equatable {
  const SupervisorOverridePayload({
    required this.terminalId,
    required this.supervisorId,
    required this.nonce,
    required this.issuedAtServerMs,
    required this.signatureHex,
  });

  final String terminalId;
  final String supervisorId;
  final String nonce;
  final int issuedAtServerMs;
  final String signatureHex;

  @override
  List<Object?> get props => <Object?>[
    terminalId,
    supervisorId,
    nonce,
    issuedAtServerMs,
    signatureHex,
  ];
}
