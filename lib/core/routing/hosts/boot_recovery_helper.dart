import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/routing/hosts/pin_lockout_helper.dart';
import 'package:pos/core/routing/hosts/split_payment_helper.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_scope.dart';
import 'package:pos/features/boot_shift/application/pin_hash_verifier.dart';
import 'package:pos/features/boot_shift/presentation/bloc/boot_recovery_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_result_state.dart';
import 'package:pos/features/boot_shift/presentation/widgets/boot_recovery_modal.dart';
import 'package:pos/features/boot_shift/presentation/widgets/supervisor_elevation_modal.dart';
import 'package:pos/features/payment_execution/application/split_payment_closure.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

Future<bool> showBootRecoveryIfNeeded(
  BuildContext context,
  GetIt locator, {
  required String terminalId,
}) async {
  final wal = locator<WalRepositoryPort>();
  final legs = await wal.getUnresolvedLegs();
  if (!context.mounted || !legs.any((leg) => BootRecoveryBloc.isDirtyBootState(leg.fsmState))) {
    return false;
  }
  final bloc = BootRecoveryBloc(
    walRepository: wal,
    paymentGateway: locator<PaymentGatewayPort>(),
    dualClock: locator<DualClock>(),
    terminalId: terminalId,
    closeSplitPayment: (orderId) async =>
        await closeSplitPayment(locator, orderId) != SplitPaymentClosure.unconfirmed,
  )..add(const BootRecoveryWalScanned());
  final navigator = Navigator.of(context, rootNavigator: true);
  await BootRecoveryModal.show(
    context: context,
    bloc: bloc,
    onAcknowledgeAndContinue: navigator.pop,
    onRequestSupervisorBypass: (modalContext) =>
        _requestSupervisorBypass(modalContext, locator, terminalId: terminalId),
  );
  unawaited(bloc.close());
  return true;
}

Future<SupervisorElevationResult?> _requestSupervisorBypass(
  BuildContext context,
  GetIt locator, {
  required String terminalId,
}) async {
  final wal = locator<WalRepositoryPort>();
  final config = await wal.getTerminalConfig();
  final operators = await wal.getActiveOperators();
  if (config == null || !context.mounted) {
    return null;
  }
  final lockoutBloc = createPinLockout(
    locator,
    scope: PinAttemptScope.supervisor,
    terminalId: terminalId,
    currency: config.moneySettings.currency,
  );
  final elevationBloc = SupervisorElevationBloc(
    operators: operators,
    allowedReasonCodes: const <StructuredReasonCode>[StructuredReasonCode.bootRecoveryDeferred],
    lockoutBloc: lockoutBloc,
    pinVerifier: locator.isRegistered<PinHashVerifier>() ? locator<PinHashVerifier>() : null,
  )..add(const SupervisorElevationReasonCodeSelected(StructuredReasonCode.bootRecoveryDeferred));
  final result = await PosModalSheet.present<SupervisorElevationResult>(
    context: context,
    builder: (dialogContext) => MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<SupervisorElevationBloc>.value(value: elevationBloc),
        BlocProvider<PinLockoutBloc>.value(value: lockoutBloc),
      ],
      child: SupervisorElevationModal(
        title: context.strings.register.elevationTitle,
        actionSummary: context.strings.bootShift.exceptionBypass,
        terminalId: terminalId,
        onScanSupervisorOverrideQr: () {},
        onAuthorized: () => Navigator.of(dialogContext).pop(elevationBloc.state.authorizedResult),
      ),
    ),
  );
  unawaited(elevationBloc.close());
  unawaited(lockoutBloc.close());
  return result;
}
