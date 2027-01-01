import 'package:equatable/equatable.dart';
import 'package:pos/features/supervisor_console/application/reversal_outcome.dart';
import 'package:pos/features/supervisor_console/application/reversal_part.dart';

final class OrderReversalState extends Equatable {
  const OrderReversalState({this.cardPart, this.isReferenceMissing = false, this.outcome});

  final ReversalPart? cardPart;
  final bool isReferenceMissing;
  final ReversalOutcome? outcome;

  @override
  List<Object?> get props => <Object?>[cardPart, isReferenceMissing, outcome];
}
