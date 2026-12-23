import 'package:aegistill_mpos/domain/entities/ledger_entry.dart';
import 'package:aegistill_mpos/domain/enums/account_code.dart';
import 'package:aegistill_mpos/domain/enums/ledger_entry_type.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// Callback generating deterministic entry IDs within a journal batch.
typedef LedgerEntryIdFactory =
    String Function({required String journalBatchId, required int lineIndex});

/// Single-sided DR/CR specification prior to hash chaining.
@immutable
final class LedgerLineSpec extends Equatable {
  const LedgerLineSpec({
    required this.accountCode,
    required this.debitMinor,
    required this.creditMinor,
    required this.entryType,
    this.orderId,
    this.paymentLegId,
  });

  const LedgerLineSpec.debit({
    required AccountCode accountCode,
    required int amountMinor,
    required LedgerEntryType entryType,
    String? orderId,
    String? paymentLegId,
  }) : this(
         accountCode: accountCode,
         debitMinor: amountMinor,
         creditMinor: 0,
         entryType: entryType,
         orderId: orderId,
         paymentLegId: paymentLegId,
       );

  const LedgerLineSpec.credit({
    required AccountCode accountCode,
    required int amountMinor,
    required LedgerEntryType entryType,
    String? orderId,
    String? paymentLegId,
  }) : this(
         accountCode: accountCode,
         debitMinor: 0,
         creditMinor: amountMinor,
         entryType: entryType,
         orderId: orderId,
         paymentLegId: paymentLegId,
       );

  final AccountCode accountCode;
  final int debitMinor;
  final int creditMinor;
  final LedgerEntryType entryType;
  final String? orderId;
  final String? paymentLegId;

  @override
  List<Object?> get props => <Object?>[
    accountCode,
    debitMinor,
    creditMinor,
    entryType,
    orderId,
    paymentLegId,
  ];
}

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
