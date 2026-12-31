import 'package:equatable/equatable.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/supervisor_console/application/end_of_day_totals.dart';

enum EndOfDayStatus { loading, loadFailed, ready, closing, closeFailed, closed }

final class EndOfDayState extends Equatable {
  const EndOfDayState({this.status = EndOfDayStatus.loading, this.totals, this.countedCash});

  final EndOfDayStatus status;
  final EndOfDayTotals? totals;
  final Money? countedCash;

  bool get canClose => status == EndOfDayStatus.ready || status == EndOfDayStatus.closeFailed;

  EndOfDayState copyWith({EndOfDayStatus? status, EndOfDayTotals? totals, Money? countedCash}) {
    return EndOfDayState(
      status: status ?? this.status,
      totals: totals ?? this.totals,
      countedCash: countedCash ?? this.countedCash,
    );
  }

  @override
  List<Object?> get props => <Object?>[status, totals, countedCash];
}
