import 'package:equatable/equatable.dart';
import 'package:pos/features/supervisor_console/application/reversal_part.dart';
import 'package:pos/features/supervisor_console/application/reversal_problem.dart';

final class ReversalOutcome extends Equatable {
  const ReversalOutcome({this.returned = const <ReversalPart>[], this.problem});

  final List<ReversalPart> returned;
  final ReversalProblem? problem;

  @override
  List<Object?> get props => <Object?>[returned, problem];
}
