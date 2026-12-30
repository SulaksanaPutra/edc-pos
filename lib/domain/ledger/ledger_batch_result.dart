import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/value_objects/money.dart';

@immutable
final class LedgerBatchResult extends Equatable {
  LedgerBatchResult({required List<LedgerEntry> entries, required this.lastHash})
    : entries = List<LedgerEntry>.unmodifiable(entries);

  final List<LedgerEntry> entries;
  final String lastHash;

  Money get totalDebitMinor =>
      entries.fold<Money>(Money.zero, (Money sum, LedgerEntry e) => sum + e.debitMinor);

  Money get totalCreditMinor =>
      entries.fold<Money>(Money.zero, (Money sum, LedgerEntry e) => sum + e.creditMinor);

  bool get isBalanced => totalDebitMinor == totalCreditMinor;

  @override
  List<Object?> get props => <Object?>[entries, lastHash];
}
