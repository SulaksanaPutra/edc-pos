import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/routing/hosts/pin_lockout_helper.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_scope.dart';
import 'package:pos/features/boot_shift/application/pin_hash_verifier.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_result_state.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_refund_bounds_state.dart';
import 'package:pos/features/boot_shift/presentation/widgets/supervisor_elevation_modal.dart';
import 'package:pos/features/supervisor_console/application/order_reversal_planner.dart';
import 'package:pos/features/supervisor_console/application/order_reversal_runner.dart';
import 'package:pos/features/supervisor_console/application/reversal_approval.dart';
import 'package:pos/features/supervisor_console/application/reversal_outcome.dart';
import 'package:pos/features/supervisor_console/application/reversal_plan.dart';
import 'package:pos/features/supervisor_console/presentation/bloc/order_reversal_bloc.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/order_reversal_sheet.dart';
import 'package:pos/ports/order_reversal_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

OrderReversalPlanner createOrderReversalPlanner(GetIt locator) => OrderReversalPlanner(
  walRepository: locator<WalRepositoryPort>(),
  reversals: locator<OrderReversalPort>(),
  clock: locator<DualClock>(),
);

OrderReversalRunner _createOrderReversalRunner(GetIt locator) => OrderReversalRunner(
  walRepository: locator<WalRepositoryPort>(),
  paymentGateway: locator<PaymentGatewayPort>(),
  clock: locator<DualClock>(),
  onError: (error, stackTrace) =>
      FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stackTrace)),
);

Future<ReversalOutcome?> reverseOrder(
  BuildContext context,
  GetIt locator, {
  required ReversalPlan plan,
  required String terminalId,
}) async {
  final result = await _requestReversalApproval(
    context,
    locator,
    plan: plan,
    terminalId: terminalId,
  );
  final reasonCode = result?.reasonCode;
  if (result == null || reasonCode == null || !context.mounted) {
    return null;
  }
  final chosenMinor = result.refundAmountMinor;
  final bloc = OrderReversalBloc(
    runner: _createOrderReversalRunner(locator),
    plan: plan,
    approval: ReversalApproval(supervisorId: result.supervisorId, reasonCode: reasonCode),
    amount: chosenMinor == null
        ? plan.unansweredRefund?.amountMinor ?? plan.maxAmount
        : Money(chosenMinor, plan.order.totalMinor.currency),
  )..add(const OrderReversalStarted());
  final outcome = await PosModalSheet.present<ReversalOutcome>(
    context: context,
    isBlocking: true,
    builder: (dialogContext) => BlocProvider<OrderReversalBloc>.value(
      value: bloc,
      child: OrderReversalSheet(
        onFinished: (finished) => Navigator.of(dialogContext).pop(finished),
      ),
    ),
  );
  unawaited(bloc.close());
  return outcome;
}

Future<SupervisorElevationResult?> _requestReversalApproval(
  BuildContext context,
  GetIt locator, {
  required ReversalPlan plan,
  required String terminalId,
}) async {
  final operators = await locator<WalRepositoryPort>().getActiveOperators();
  if (!context.mounted) {
    return null;
  }
  final lockoutBloc = createPinLockout(
    locator,
    scope: PinAttemptScope.supervisor,
    terminalId: terminalId,
    currency: plan.order.totalMinor.currency,
  );
  final canChooseAmount = !plan.isVoid && plan.unansweredRefund == null;
  final elevationBloc = SupervisorElevationBloc(
    operators: operators,
    allowedReasonCodes: const <StructuredReasonCode>[
      StructuredReasonCode.customerCancellation,
      StructuredReasonCode.defectiveProduct,
      StructuredReasonCode.duplicateCharge,
      StructuredReasonCode.fraudDispute,
    ],
    lockoutBloc: lockoutBloc,
    refundBounds: canChooseAmount
        ? SupervisorRefundBounds(maxRefundableMinor: plan.maxAmount.minor)
        : null,
    requiresVelocityReauth: plan.needsCardActivityCheck,
    pinVerifier: locator.isRegistered<PinHashVerifier>() ? locator<PinHashVerifier>() : null,
  );
  final result = await PosModalSheet.present<SupervisorElevationResult>(
    context: context,
    builder: (dialogContext) {
      void finish() => Navigator.of(dialogContext).pop(elevationBloc.state.authorizedResult);
      return MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<SupervisorElevationBloc>.value(value: elevationBloc),
          BlocProvider<PinLockoutBloc>.value(value: lockoutBloc),
        ],
        child: plan.isVoid
            ? SupervisorElevationModal(
                title: context.strings.supervisor.approveVoid,
                actionSummary: context.strings.supervisor.approveVoidSummary,
                terminalId: terminalId,
                onScanSupervisorOverrideQr: () {},
                onAuthorized: finish,
              )
            : SupervisorElevationModal(
                title: context.strings.supervisor.approveRefund,
                actionSummary: context.strings.supervisor.approveRefundSummary,
                terminalId: terminalId,
                onScanSupervisorOverrideQr: () {},
                onAuthorized: finish,
              ),
      );
    },
  );
  unawaited(elevationBloc.close());
  unawaited(lockoutBloc.close());
  return result;
}
