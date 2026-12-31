import 'package:equatable/equatable.dart';

final class PinAttemptRecord extends Equatable {
  const PinAttemptRecord({this.failures = 0, this.lockedUntilMonotonicMs});

  final int failures;
  final int? lockedUntilMonotonicMs;

  @override
  List<Object?> get props => <Object?>[failures, lockedUntilMonotonicMs];
}
