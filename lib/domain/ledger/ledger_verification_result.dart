import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
import 'package:pos/domain/value_objects/money.dart';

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
  final Money totalDebitMinor;
  final Money totalCreditMinor;
  final int entryCount;
  final List<String> errors;

  Money get netDeltaMinor => totalDebitMinor - totalCreditMinor;

  @override
  List<Object?> get props => <Object?>[
    isValid,
    totalDebitMinor,
    totalCreditMinor,
    entryCount,
    errors,
  ];
}
