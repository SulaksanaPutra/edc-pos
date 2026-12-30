import 'package:equatable/equatable.dart';
import 'package:pos/ports/master_data_sync_port.dart';

sealed class AppBootstrapEvent extends Equatable {
  const AppBootstrapEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class AppBootstrapStarted extends AppBootstrapEvent {
  const AppBootstrapStarted();
}

final class AppBootstrapProgressUpdated extends AppBootstrapEvent {
  const AppBootstrapProgressUpdated(this.snapshot);

  final SyncProgressSnapshot snapshot;

  @override
  List<Object?> get props => <Object?>[snapshot];
}

final class AppBootstrapOfflineContinued extends AppBootstrapEvent {
  const AppBootstrapOfflineContinued();
}
