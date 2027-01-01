import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/entities/order_void.dart';
import 'package:pos/domain/entities/refund_record.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/domain/enums/ledger_entry_type.dart';
import 'package:pos/domain/financial/money_rounding.dart';
import 'package:pos/domain/ledger/ledger_batch_result.dart';
import 'package:pos/domain/ledger/ledger_journal_engine.dart';
import 'package:pos/domain/ledger/reversal_rejected_exception.dart';
import 'package:pos/domain/value_objects/money.dart';

final class OrderReversalJournal {
  OrderReversalJournal(List<LedgerEntry> orderEntries)
    : _entries = List<LedgerEntry>.unmodifiable(orderEntries);

  final List<LedgerEntry> _entries;

  static const LedgerJournalEngine _engine = LedgerJournalEngine();

  static const Set<AccountCode> _moneyAccounts = <AccountCode>{
    AccountCode.cash,
    AccountCode.merchantClearing,
    AccountCode.walletEscrow,
  };

  static const Set<LedgerEntryType> _receiptTypes = <LedgerEntryType>{
    LedgerEntryType.capture,
    LedgerEntryType.hold,
    LedgerEntryType.releaseHold,
  };

  LedgerBatchResult buildVoid(OrderVoid orderVoid) {
    if (_entries.isEmpty) {
      throw ReversalRejectedException('Order ${orderVoid.orderId} has no recorded sale.');
    }
    if (_entries.any(
      (entry) =>
          entry.entryType == LedgerEntryType.voidTransaction ||
          entry.entryType == LedgerEntryType.refund,
    )) {
      throw ReversalRejectedException('Order ${orderVoid.orderId} was already reversed.');
    }
    return _engine.buildVoidMirrorBatch(
      journalBatchId: orderVoid.id,
      originalEntries: _entries,
      previousHash: _entries.last.entryHash,
      createdAtServerMs: orderVoid.createdAtServerMs,
    );
  }

  LedgerBatchResult buildRefund(RefundRecord refund) {
    if (_entries.isEmpty) {
      throw ReversalRejectedException('Order ${refund.orderId} has no recorded sale.');
    }
    final amountMinor = refund.amountMinor;
    final legId = refund.paymentLegId;
    final receipts = _entries.where(_isReceipt).toList(growable: false);
    final payments = _net(receipts);
    final returnedPayments = -_net(_entries.where(_isReturnedPayment));
    final credit = _net(_entries.where(_isCreditUse));
    final returnedCredit = -_net(_entries.where(_isReturnedCredit));

    final Money availableMinor;
    final AccountCode sourceAccount;
    if (legId == null) {
      if (returnedPayments != payments) {
        throw ReversalRejectedException(
          'Order ${refund.orderId} must return its payments before its booking credit.',
        );
      }
      availableMinor = credit - returnedCredit;
      sourceAccount = AccountCode.customerDeposits;
    } else {
      final legReceipts = receipts
          .where((entry) => entry.paymentLegId == legId)
          .toList(growable: false);
      if (legReceipts.isEmpty) {
        throw ReversalRejectedException('Payment $legId received no money.');
      }
      availableMinor =
          _net(legReceipts) +
          _net(_entries.where((entry) => entry.paymentLegId == legId && _isReturnedPayment(entry)));
      sourceAccount = legReceipts.first.accountCode;
    }
    if (amountMinor > availableMinor) {
      throw ReversalRejectedException(
        'Refund $amountMinor is more than the $availableMinor left to return.',
      );
    }

    final billMinor = payments + credit;
    final refundedAfterMinor = returnedPayments + returnedCredit + amountMinor;
    final taxMinor = -_net(_ofType(AccountCode.taxPayable, LedgerEntryType.taxAccrual));
    final returnedTaxMinor = _net(_ofType(AccountCode.taxPayable, LedgerEntryType.refund));
    final taxDueAfterMinor = Money(
      MoneyRounding.proportionalShare(
        total: taxMinor.minor,
        part: refundedAfterMinor.minor,
        whole: billMinor.minor,
      ),
      taxMinor.currency,
    );

    return _engine.buildRefundBatch(
      journalBatchId: refund.id,
      orderId: refund.orderId,
      paymentLegId: legId,
      sourceAccount: sourceAccount,
      salesAccount: _isAdvancePayment ? AccountCode.customerDeposits : AccountCode.grossSales,
      refundAmountMinor: amountMinor,
      taxAdjustmentMinor: taxDueAfterMinor - returnedTaxMinor,
      roundingEntries: refundedAfterMinor == billMinor
          ? _entries
                .where((entry) => entry.entryType == LedgerEntryType.cashRounding)
                .toList(growable: false)
          : const <LedgerEntry>[],
      previousHash: _entries.last.entryHash,
      createdAtServerMs: refund.createdAtServerMs,
    );
  }

  bool get _isAdvancePayment =>
      _ofType(AccountCode.customerDeposits, LedgerEntryType.capture).isNotEmpty;

  bool _isReceipt(LedgerEntry entry) =>
      _moneyAccounts.contains(entry.accountCode) && _receiptTypes.contains(entry.entryType);

  bool _isReturnedPayment(LedgerEntry entry) =>
      _moneyAccounts.contains(entry.accountCode) && entry.entryType == LedgerEntryType.refund;

  bool _isCreditUse(LedgerEntry entry) =>
      entry.accountCode == AccountCode.customerDeposits &&
      entry.entryType == LedgerEntryType.depositUse;

  bool _isReturnedCredit(LedgerEntry entry) =>
      entry.accountCode == AccountCode.customerDeposits &&
      entry.entryType == LedgerEntryType.refund &&
      entry.creditMinor.isPositive;

  Iterable<LedgerEntry> _ofType(AccountCode account, LedgerEntryType type) =>
      _entries.where((entry) => entry.accountCode == account && entry.entryType == type);

  Money _net(Iterable<LedgerEntry> entries) => entries.fold(
    Money.zero(_entries.first.debitMinor.currency),
    (sum, entry) => sum + entry.debitMinor - entry.creditMinor,
  );
}
