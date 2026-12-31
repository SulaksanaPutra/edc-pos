import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/routing/hosts/pin_lockout_helper.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_scope.dart';
import 'package:pos/features/boot_shift/application/pin_hash_verifier.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_result_state.dart';
import 'package:pos/features/boot_shift/presentation/widgets/supervisor_elevation_modal.dart';
import 'package:pos/ports/wal_repository_port.dart';

Future<SupervisorElevationResult?> requestEndOfDayApproval(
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
    allowedReasonCodes: const <StructuredReasonCode>[StructuredReasonCode.eodVarianceApproved],
    lockoutBloc: lockoutBloc,
    pinVerifier: locator.isRegistered<PinHashVerifier>() ? locator<PinHashVerifier>() : null,
  )..add(const SupervisorElevationReasonCodeSelected(StructuredReasonCode.eodVarianceApproved));
  final result = await PosModalSheet.present<SupervisorElevationResult>(
    context: context,
    builder: (dialogContext) => MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<SupervisorElevationBloc>.value(value: elevationBloc),
        BlocProvider<PinLockoutBloc>.value(value: lockoutBloc),
      ],
      child: SupervisorElevationModal(
        title: context.strings.supervisor.approveClosing,
        actionSummary: context.strings.supervisor.approveClosingSummary,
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
