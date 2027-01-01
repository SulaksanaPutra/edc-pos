import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/supervisor_console/application/end_of_day_totals.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/order_reversal_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

final class EndOfDayTotalsLoader {
  const EndOfDayTotalsLoader({
    required WalRepositoryPort walRepository,
    required OrderReversalPort reversals,
    required EdcDriverPort edcDriver,
    required PaymentGatewayPort paymentGateway,
    this.onSourceError,
  }) : _walRepository = walRepository,
       _reversals = reversals,
       _edcDriver = edcDriver,
       _paymentGateway = paymentGateway;

  final WalRepositoryPort _walRepository;
  final OrderReversalPort _reversals;
  final EdcDriverPort _edcDriver;
  final PaymentGatewayPort _paymentGateway;
  final void Function(Object error, StackTrace stackTrace)? onSourceError;

  Future<EndOfDayTotals> load(ShiftSession shift) async {
    final paidLegs = await _walRepository.getPaidLegsInBatch(shift.batchNumber);
    final heldOrders = await _walRepository.getHeldOrders(shift.id);
    final unfinishedPaymentCount = await _countUnfinishedStorePayments();
    final refundsByTender = await _reversals.getRefundTotalsSince(shift.openedAtServerMs);
    Money? terminalCard;
    AcquirerClearingSummary? bank;
    try {
      final terminal = await _edcDriver.queryBatchTotals();
      terminalCard = terminal.totalMinor;
      bank = await _paymentGateway.fetchClearingSummary(terminal.batchId);
    } on Exception catch (error, stackTrace) {
      onSourceError?.call(error, stackTrace);
    }
    return EndOfDayTotals(
      openingFloat: shift.openingFloatMinor,
      paidLegs: paidLegs,
      heldOrderCount: heldOrders.length,
      unfinishedPaymentCount: unfinishedPaymentCount,
      refundsByTender: refundsByTender,
      terminalCard: terminalCard,
      bankCard: bank?.cardTotalMinor,
      bankDigital: bank?.qrisWalletTotalMinor,
    );
  }

  Future<int> _countUnfinishedStorePayments() async {
    var count = 0;
    for (final leg in await _walRepository.getUnresolvedLegs()) {
      if (leg.fsmState == PaymentLegState.initiated) {
        continue;
      }
      final order = await _walRepository.getOrderById(leg.orderId);
      if (order?.resellerId == null) {
        count += 1;
      }
    }
    return count;
  }
}
