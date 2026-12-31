import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/domain/enums/ledger_entry_type.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/ports/wal_repository_port.dart';

final class SinglePaymentCompleter {
  const SinglePaymentCompleter(this._walRepository);

  final WalRepositoryPort _walRepository;

  static List<LedgerEntry> captureEntries(PaymentLeg leg, {required int createdAtServerMs}) {
    final zero = Money.zero(leg.amountMinor.currency);
    LedgerEntry entry(int number, AccountCode account, Money debit, Money credit) => LedgerEntry(
      id: 'led-${leg.orderId}-$number',
      journalBatchId: 'batch-${leg.orderId}',
      orderId: leg.orderId,
      paymentLegId: leg.id,
      accountCode: account,
      debitMinor: debit,
      creditMinor: credit,
      entryType: LedgerEntryType.capture,
      entryHash: 'hash-${leg.orderId}-$number',
      createdAtServerMs: createdAtServerMs,
    );
    return <LedgerEntry>[
      entry(
        1,
        leg.tenderType == TenderType.cash ? AccountCode.cash : AccountCode.merchantClearing,
        leg.amountMinor,
        zero,
      ),
      entry(2, AccountCode.grossSales, zero, leg.amountMinor),
    ];
  }

  Future<bool> completePaidLeg(PaymentLeg paidLeg) async {
    final order = await _walRepository.getOrderById(paidLeg.orderId);
    final legs = await _walRepository.getLegsForOrder(paidLeg.orderId);
    final isSinglePayment = order != null && legs.length == 1;
    if (isSinglePayment) {
      final ledger = await _walRepository.getLedgerEntriesForOrder(order.id);
      if (ledger.isEmpty) {
        await _walRepository.appendLedgerBatch(
          captureEntries(paidLeg, createdAtServerMs: paidLeg.updatedAtServerMs),
        );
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
