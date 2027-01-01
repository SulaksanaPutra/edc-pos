import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/ledger/ledger_journal_engine.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/ports/wal_repository_port.dart';

final class SinglePaymentCompleter {
  const SinglePaymentCompleter(this._walRepository);

  final WalRepositoryPort _walRepository;

  static const LedgerJournalEngine _engine = LedgerJournalEngine();

  Future<List<LedgerEntry>> _saleEntries(Order order, PaymentLeg leg) async {
    final booking = order.resellerBooking;
    if (booking != null && booking.dueAtCheckInMinor.isPositive) {
      return _engine
          .buildCaptureBatch(
            journalBatchId: 'batch-${order.id}',
            orderId: order.id,
            paymentLegId: leg.id,
            tenderType: leg.tenderType,
            amountMinor: leg.amountMinor,
            previousHash: LedgerJournalEngine.genesisHash,
            createdAtServerMs: leg.updatedAtServerMs,
            creditAccount: AccountCode.customerDeposits,
          )
          .entries;
    }
    return _engine
        .buildCompleteSaleBatch(
          journalBatchId: 'batch-${order.id}',
          orderId: order.id,
          paymentLegId: leg.id,
          tenderType: leg.tenderType,
          captureAmountMinor: leg.amountMinor,
          depositMinor: order.depositPaidMinor,
          taxMinor: order.taxMinor,
          mdrMinor: leg.tenderType == TenderType.cash
              ? Money.zero(leg.amountMinor.currency)
              : order.mdrMinor,
          cashRoundingMinor: order.cashRoundingMinor,
          cashRoundingStep: await _cashRoundingStep(order),
          previousHash: LedgerJournalEngine.genesisHash,
          createdAtServerMs: leg.updatedAtServerMs,
        )
        .entries;
  }

  Future<Money> _cashRoundingStep(Order order) async {
    if (order.cashRoundingMinor.isZero) {
      return order.cashRoundingMinor;
    }
    final config = await _walRepository.getTerminalConfig();
    if (config == null) {
      throw StateError('Store settings must be loaded before recording a rounded payment.');
    }
    return config.moneySettings.cashRoundingStep;
  }

  Future<void> completeWithNothingDue(Order lockedOrder, {required int paidAtServerMs}) async {
    final entries = _engine
        .buildDepositUseBatch(
          journalBatchId: 'batch-${lockedOrder.id}',
          orderId: lockedOrder.id,
          paymentLegId: null,
          depositMinor: lockedOrder.depositPaidMinor ?? Money.zero(lockedOrder.totalMinor.currency),
          taxMinor: lockedOrder.taxMinor,
          previousHash: LedgerJournalEngine.genesisHash,
          createdAtServerMs: paidAtServerMs,
        )
        .entries;
    if (entries.isNotEmpty) {
      await _walRepository.appendLedgerBatch(entries);
    }
    await _walRepository.markOrderPaid(
      lockedOrder.copyWith(
        status: OrderStatus.paid,
        version: lockedOrder.version + 1,
        updatedAtServerMs: paidAtServerMs,
      ),
    );
  }

  Future<bool> completePaidLeg(PaymentLeg paidLeg) async {
    final order = await _walRepository.getOrderById(paidLeg.orderId);
    final legs = await _walRepository.getLegsForOrder(paidLeg.orderId);
    final isSinglePayment = order != null && legs.length == 1;
    if (isSinglePayment) {
      final ledger = await _walRepository.getLedgerEntriesForOrder(order.id);
      if (ledger.isEmpty) {
        await _walRepository.appendLedgerBatch(await _saleEntries(order, paidLeg));
      }
      if (order.status == OrderStatus.locked) {
        await _walRepository.markOrderPaid(
          order.copyWith(
            status: OrderStatus.paid,
            version: order.version + 1,
            updatedAtServerMs: paidLeg.updatedAtServerMs,
          ),
        );
      }
    }
    await _walRepository.updatePaymentLeg(paidLeg);
    return isSinglePayment;
  }

  Future<void> closeUnpaidLeg(PaymentLeg unpaidLeg) async {
    await _walRepository.updatePaymentLeg(unpaidLeg);
    final order = await _walRepository.getOrderById(unpaidLeg.orderId);
    if (order == null || order.status != OrderStatus.locked) {
      return;
    }
    final legs = await _walRepository.getLegsForOrder(order.id);
    if (legs.length == 1) {
      await _walRepository.cancelLockedOrder(
        order.copyWith(
          status: OrderStatus.cancelled,
          version: order.version + 1,
          updatedAtServerMs: unpaidLeg.updatedAtServerMs,
        ),
      );
    }
  }
}
