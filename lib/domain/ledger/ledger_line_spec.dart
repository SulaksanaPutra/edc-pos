import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/domain/enums/ledger_entry_type.dart';
import 'package:pos/domain/value_objects/money.dart';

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
    required Money amountMinor,
    required LedgerEntryType entryType,
    String? orderId,
    String? paymentLegId,
  }) : this(
         accountCode: accountCode,
         debitMinor: amountMinor,
         creditMinor: Money.zero,
         entryType: entryType,
         orderId: orderId,
         paymentLegId: paymentLegId,
       );

  const LedgerLineSpec.credit({
    required AccountCode accountCode,
    required Money amountMinor,
    required LedgerEntryType entryType,
    String? orderId,
    String? paymentLegId,
  }) : this(
         accountCode: accountCode,
         debitMinor: Money.zero,
         creditMinor: amountMinor,
         entryType: entryType,
         orderId: orderId,
         paymentLegId: paymentLegId,
       );

  final AccountCode accountCode;
  final Money debitMinor;
  final Money creditMinor;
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
