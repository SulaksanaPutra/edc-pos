import 'package:equatable/equatable.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_result_state.dart';

sealed class BootRecoveryEvent extends Equatable {
  const BootRecoveryEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class BootRecoveryWalScanned extends BootRecoveryEvent {
  const BootRecoveryWalScanned();
}

final class BootRecoveryBypassTimerRefreshed extends BootRecoveryEvent {
  const BootRecoveryBypassTimerRefreshed();
}

final class BootRecoveryLegReconciliationRequested extends BootRecoveryEvent {
  const BootRecoveryLegReconciliationRequested();
}

final class BootRecoverySupervisorBypassConfirmed extends BootRecoveryEvent {
  const BootRecoverySupervisorBypassConfirmed(this.elevation);

  final SupervisorElevationResult elevation;

  @override
  List<Object?> get props => <Object?>[elevation];
}
