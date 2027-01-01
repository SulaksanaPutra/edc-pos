import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/value_objects/notice.dart';

final class ResellerBookingState extends Equatable {
  const ResellerBookingState({this.booking, this.isCreating = false, this.errorNotice});

  final Booking? booking;
  final bool isCreating;
  final Notice? errorNotice;

  @override
  List<Object?> get props => <Object?>[booking, isCreating, errorNotice];
}
