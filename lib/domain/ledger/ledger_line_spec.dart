import 'package:aegistill_mpos/domain/enums/account_code.dart';
import 'package:aegistill_mpos/domain/enums/ledger_entry_type.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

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
