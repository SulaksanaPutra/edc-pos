import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/supervisor_console/application/order_reversal_runner.dart';
import 'package:pos/features/supervisor_console/application/reversal_approval.dart';
import 'package:pos/features/supervisor_console/application/reversal_part.dart';
import 'package:pos/features/supervisor_console/application/reversal_plan.dart';
import 'package:pos/features/supervisor_console/presentation/bloc/order_reversal_event.dart';
import 'package:pos/features/supervisor_console/presentation/bloc/order_reversal_state.dart';

export 'package:pos/features/supervisor_console/presentation/bloc/order_reversal_event.dart';
export 'package:pos/features/supervisor_console/presentation/bloc/order_reversal_state.dart';

class OrderReversalBloc extends Bloc<OrderReversalEvent, OrderReversalState> {
  OrderReversalBloc({
    required OrderReversalRunner runner,
    required this.plan,
    required ReversalApproval approval,
    required Money amount,
  }) : _runner = runner,
       _approval = approval,
       _amount = amount,
       super(const OrderReversalState()) {
    on<OrderReversalStarted>(_onStarted);
    on<OrderReversalCardReferenceEntered>(_onCardReferenceEntered);
    on<OrderReversalCardReferenceCancelled>(_onCardReferenceCancelled);
  }

  final OrderReversalRunner _runner;
  final ReversalPlan plan;
  final ReversalApproval _approval;
  final Money _amount;
  Completer<String?>? _cardReference;

  Future<void> _onStarted(OrderReversalStarted event, Emitter<OrderReversalState> emit) async {
    Future<String?> askCardReference(ReversalPart part) {
      if (isClosed) {
        return Future<String?>.value();
      }
      final answer = Completer<String?>();
      _cardReference = answer;
      emit(OrderReversalState(cardPart: part));
      return answer.future;
    }

    final outcome = plan.isVoid
        ? await _runner.executeVoid(plan, _approval, askCardReference: askCardReference)
        : await _runner.executeRefund(
            plan,
            _approval,
            amount: _amount,
            askCardReference: askCardReference,
          );
    if (isClosed) {
      return;
    }
    emit(OrderReversalState(outcome: outcome));
  }

  void _onCardReferenceEntered(
    OrderReversalCardReferenceEntered event,
    Emitter<OrderReversalState> emit,
  ) {
    final reference = event.reference.trim();
    if (reference.isEmpty) {
      emit(OrderReversalState(cardPart: state.cardPart, isReferenceMissing: true));
      return;
    }
    emit(const OrderReversalState());
    _answerCardReference(reference);
  }

  void _onCardReferenceCancelled(
    OrderReversalCardReferenceCancelled event,
    Emitter<OrderReversalState> emit,
  ) {
    emit(const OrderReversalState());
    _answerCardReference(null);
  }

  void _answerCardReference(String? reference) {
    final answer = _cardReference;
    _cardReference = null;
    answer?.complete(reference);
  }

  @override
  Future<void> close() {
    _answerCardReference(null);
    return super.close();
  }
}
