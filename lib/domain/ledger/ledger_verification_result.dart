import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// Result of zero-sum conservation and/or SHA-256 hash-chain verification.
@immutable
final class LedgerVerificationResult extends Equatable {
  LedgerVerificationResult({
    required this.isValid,
    required this.totalDebitMinor,
    required this.totalCreditMinor,
    required this.entryCount,
    List<String> errors = const <String>[],
  }) : errors = List<String>.unmodifiable(errors);

  final bool isValid;
  final int totalDebitMinor;
  final int totalCreditMinor;
  final int entryCount;
  final List<String> errors;

  int get netDeltaMinor => totalDebitMinor - totalCreditMinor;

  @override
  List<Object?> get props => <Object?>[
    isValid,
    totalDebitMinor,
    totalCreditMinor,
    entryCount,
    errors,
  ];
}
