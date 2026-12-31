import 'package:get_it/get_it.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_log.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_scope.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_bloc.dart';
import 'package:pos/ports/wal_repository_port.dart';

PinLockoutBloc createPinLockout(
  GetIt locator, {
  required PinAttemptScope scope,
  required String terminalId,
  required Currency currency,
}) => PinLockoutBloc(
  dualClock: locator<DualClock>(),
  walRepository: locator<WalRepositoryPort>(),
  terminalId: terminalId,
  currency: currency,
  attemptLog: locator<PinAttemptLog>(),
  scope: scope,
);
