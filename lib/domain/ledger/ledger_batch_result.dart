import 'package:aegistill_mpos/domain/entities/ledger_entry.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// Immutable output of a journal batch generation call.
@immutable
final class LedgerBatchResult extends Equatable {
  LedgerBatchResult({required List<LedgerEntry> entries, required this.lastHash})
    : entries = List<LedgerEntry>.unmodifiable(entries);

  final List<LedgerEntry> entries;
  final String lastHash;

  int get totalDebitMinor => entries.fold<int>(0, (int sum, LedgerEntry e) => sum + e.debitMinor);

  int get totalCreditMinor => entries.fold<int>(0, (int sum, LedgerEntry e) => sum + e.creditMinor);

  bool get isBalanced => totalDebitMinor == totalCreditMinor;

  @override
  List<Object?> get props => <Object?>[entries, lastHash];
}
