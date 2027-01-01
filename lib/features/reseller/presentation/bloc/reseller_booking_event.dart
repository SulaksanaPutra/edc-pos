import 'package:equatable/equatable.dart';

sealed class ResellerBookingEvent extends Equatable {
  const ResellerBookingEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class ResellerBookingCreationRequested extends ResellerBookingEvent {
  const ResellerBookingCreationRequested();
}
