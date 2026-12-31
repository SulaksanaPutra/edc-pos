import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/routing/hosts/pin_lockout_helper.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_scope.dart';
import 'package:pos/features/boot_shift/application/pin_hash_verifier.dart';
import 'package:pos/features/boot_shift/presentation/bloc/terminal_lock_bloc.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_lock_modal.dart';
import 'package:pos/ports/wal_repository_port.dart';

Future<bool> showTerminalLock(
  BuildContext context,
  GetIt locator,
  AppRouteCoordinator coordinator, {
  required ShiftSession shift,
}) async {
  final wal = locator<WalRepositoryPort>();
  final clock = locator<DualClock>();
  final operators = await wal.getActiveOperators();
  if (!context.mounted) {
    return false;
  }
  final lockoutBloc = createPinLockout(
    locator,
    scope: PinAttemptScope.staff,
    terminalId: shift.terminalId,
    currency: shift.openingFloatMinor.currency,
  );
  final lockBloc = TerminalLockBloc(
    initialShift: shift,
    operators: operators,
    walRepository: wal,
    sessionContext: coordinator.sessionContext,
    lockoutBloc: lockoutBloc,
    clock: clock,
    pinVerifier: locator.isRegistered<PinHashVerifier>() ? locator<PinHashVerifier>() : null,
  )..add(const TerminalLockShiftRequested());
  final navigator = Navigator.of(context, rootNavigator: true);
  final owner = operators.where((op) => op.id == shift.activeOperatorId).firstOrNull;

  await TerminalLockModal.show(
    context: context,
    lockBloc: lockBloc,
    lockoutBloc: lockoutBloc,
    activeOwnerName: owner?.displayName ?? '-',
    terminalId: shift.terminalId,
    onScanSupervisorOverrideQr: () {},
    onUnlocked: () {
      coordinator.activeShift = lockBloc.state.shift;
      navigator.pop();
    },
  );

  final isUnlocked = lockBloc.state.isUnlocked;
  unawaited(lockBloc.close());
  unawaited(lockoutBloc.close());
  return isUnlocked;
}
