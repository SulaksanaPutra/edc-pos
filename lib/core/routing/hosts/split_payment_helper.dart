import 'package:get_it/get_it.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/features/payment_execution/application/split_payment_closer.dart';
import 'package:pos/features/payment_execution/application/split_payment_closure.dart';
import 'package:pos/features/supervisor_console/application/shift_sales_loader.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

Future<SplitPaymentClosure> closeSplitPayment(GetIt locator, String orderId) async {
  final wal = locator<WalRepositoryPort>();
  final config = await wal.getTerminalConfig();
  if (config == null) {
    return SplitPaymentClosure.unconfirmed;
  }
  return SplitPaymentCloser(
    walRepository: wal,
    paymentGateway: locator<PaymentGatewayPort>(),
    dualClock: locator<DualClock>(),
    cashRoundingStep: config.moneySettings.cashRoundingStep,
  ).close(orderId);
}

Future<bool> closeOpenSplitPayments(GetIt locator) async {
  final orderIds = await locator<WalRepositoryPort>().getOpenSplitOrderIds();
  var hasClosedAny = false;
  for (final orderId in orderIds) {
    final closure = await closeSplitPayment(locator, orderId);
    hasClosedAny = hasClosedAny || closure != SplitPaymentClosure.unconfirmed;
  }
  return hasClosedAny;
}

Future<void> closeAbandonedSplit(
  GetIt locator,
  AppRouteCoordinator coordinator,
  String orderId,
) async {
  final shiftId = coordinator.shiftId;
  final closure = await closeSplitPayment(locator, orderId);
  if (closure != SplitPaymentClosure.completed) {
    return;
  }
  final sales = await ShiftSalesLoader(locator<WalRepositoryPort>()).load(shiftId);
  if (coordinator.shiftId == shiftId) {
    coordinator.restoreShiftSales(sales);
  }
}
