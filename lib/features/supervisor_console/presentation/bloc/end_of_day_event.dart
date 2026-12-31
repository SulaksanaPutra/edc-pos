import 'package:equatable/equatable.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';

sealed class EndOfDayEvent extends Equatable {
  const EndOfDayEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class EndOfDayLoadRequested extends EndOfDayEvent {
  const EndOfDayLoadRequested();
}

final class EndOfDayCashCounted extends EndOfDayEvent {
  const EndOfDayCashCounted(this.amountMinor);

  final int amountMinor;

  @override
  List<Object?> get props => <Object?>[amountMinor];
}

final class EndOfDayCloseRequested extends EndOfDayEvent {
  const EndOfDayCloseRequested({
    required this.openExceptionCount,
    this.reasonCode,
    this.supervisorId,
  });

  final int openExceptionCount;
  final StructuredReasonCode? reasonCode;
  final String? supervisorId;

  @override
  List<Object?> get props => <Object?>[openExceptionCount, reasonCode, supervisorId];
}
