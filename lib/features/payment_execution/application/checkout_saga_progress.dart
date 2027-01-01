import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/ledger_entry_type.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/ledger/ledger_batch_result.dart';
import 'package:pos/domain/ledger/ledger_journal_engine.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/payment_execution/application/checkout_saga_ledger_writer.dart';
import 'package:pos/ports/wal_repository_port.dart';

final class CheckoutSagaProgress {
  CheckoutSagaProgress({
    required this.order,
    required List<PaymentLeg> legs,
    required List<LedgerEntry> entries,
    required this.lastHash,
    required WalRepositoryPort walRepository,
    required CheckoutSagaLedgerWriter ledgerWriter,
  }) : legs = List<PaymentLeg>.of(legs),
       entries = List<LedgerEntry>.of(entries),
       _walRepository = walRepository,
       _ledgerWriter = ledgerWriter;

  final Order order;
  final List<PaymentLeg> legs;
  final List<LedgerEntry> entries;
  String lastHash;
  final WalRepositoryPort _walRepository;
  final CheckoutSagaLedgerWriter _ledgerWriter;

  bool get isFullyPaid =>
      legs.every((leg) => leg.fsmState == PaymentLegState.paid) &&
      legs.fold<int>(0, (sum, leg) => sum + leg.amountMinor.minor) == order.totalMinor.minor;

  Notice get interruptionNotice {
    final unconfirmed = legs.indexWhere(
      (leg) =>
          leg.fsmState == PaymentLegState.inFlight ||
          leg.fsmState == PaymentLegState.unknownTimeout,
    );
    if (unconfirmed >= 0) {
      return Notice(NoticeCode.splitPaymentUnconfirmed, count: unconfirmed + 1);
    }
    final failed = legs.indexWhere((leg) => leg.fsmState == PaymentLegState.failed);
    if (failed >= 0) {
      return Notice(NoticeCode.splitPaymentFailed, count: failed + 1);
    }
    return legs.any((leg) => leg.fsmState.isCollected)
        ? const Notice(NoticeCode.splitSaveFailed)
        : const Notice(NoticeCode.paymentNotCompleted);
  }

  Future<void> saveLeg(int index, {required int createdAtServerMs}) async {
    final leg = legs[index];
    await _walRepository.updatePaymentLeg(leg);
    _addBatch(await _recordMissingBatch(index, leg, createdAtServerMs));
    final depositMinor = order.depositPaidMinor;
    if (depositMinor != null &&
        depositMinor.isPositive &&
        isFullyPaid &&
        !_hasEntry(LedgerEntryType.depositUse)) {
      _addBatch(
        await _ledgerWriter.recordDepositUse(
          order: order,
          leg: leg,
          depositMinor: depositMinor,
          previousHash: lastHash,
          createdAtServerMs: createdAtServerMs,
        ),
      );
    }
  }

  void _addBatch(LedgerBatchResult? batch) {
    if (batch == null) return;
    entries.addAll(batch.entries);
    lastHash = batch.lastHash;
  }

  Future<LedgerBatchResult?> _recordMissingBatch(
    int index,
    PaymentLeg leg,
    int createdAtServerMs,
  ) async {
    final hasHold = _hasEntry(LedgerEntryType.hold, leg.id);
    if (leg.fsmState == PaymentLegState.held && !hasHold) {
      return _ledgerWriter.recordHoldReserve(
        order: order,
        leg: leg,
        previousHash: lastHash,
        createdAtServerMs: createdAtServerMs,
      );
    }
    if (leg.fsmState == PaymentLegState.reversed &&
        hasHold &&
        !_hasEntry(LedgerEntryType.releaseHold, leg.id)) {
      return _ledgerWriter.recordHoldRelease(
        order: order,
        leg: leg,
        previousHash: lastHash,
        createdAtServerMs: createdAtServerMs,
      );
    }
    if (leg.fsmState != PaymentLegState.paid || _hasEntry(LedgerEntryType.capture, leg.id)) {
      return null;
    }
    final taxMinor = LedgerJournalEngine.allocateProRataTax(
      totalTaxMinor: order.taxMinor,
      legAmountsMinor: legs.map((l) => l.amountMinor).toList(growable: false),
    )[index].minor;
    final isCash = leg.tenderType == TenderType.cash;
    final mdrMinor = isCash || _hasEntry(LedgerEntryType.mdrExpense) ? 0 : order.mdrMinor.minor;
    if (hasHold) {
      return _ledgerWriter.recordHoldCommit(
        order: order,
        leg: leg,
        taxMinor: taxMinor,
        mdrMinor: mdrMinor,
        previousHash: lastHash,
        createdAtServerMs: createdAtServerMs,
      );
    }
    return _ledgerWriter.recordCapture(
      order: order,
      leg: leg,
      taxMinor: taxMinor,
      mdrMinor: mdrMinor,
      cashRoundingMinor: isCash && !_hasEntry(LedgerEntryType.cashRounding)
          ? order.cashRoundingMinor.minor
          : 0,
      previousHash: lastHash,
      createdAtServerMs: createdAtServerMs,
    );
  }

  bool _hasEntry(LedgerEntryType type, [String? legId]) => entries.any(
    (entry) => entry.entryType == type && (legId == null || entry.paymentLegId == legId),
  );
}
