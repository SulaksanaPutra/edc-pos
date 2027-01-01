import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/exception_event.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/fsm/reversal_action.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/supervisor_console/application/reversal_part.dart';

final class ReversalPlan extends Equatable {
  const ReversalPlan({
    required this.order,
    required this.action,
    required this.returnable,
    this.unansweredRefund,
    this.needsCardActivityCheck = false,
  });

  final Order order;
  final ReversalAction action;
  final List<ReversalPart> returnable;
  final ExceptionEvent? unansweredRefund;
  final bool needsCardActivityCheck;

  bool get isVoid => action == ReversalAction.voidTransaction;

  Money get maxAmount =>
      returnable.fold(Money.zero(order.totalMinor.currency), (sum, part) => sum + part.amount);

  List<ReversalPart> partsFor(Money amount) {
    final parts = <ReversalPart>[];
    var left = amount;
    for (final part in returnable) {
      if (!left.isPositive) {
        break;
      }
      final share = left > part.amount ? part.amount : left;
      parts.add(ReversalPart(leg: part.leg, amount: share));
      left -= share;
    }
    return parts;
  }

  @override
  List<Object?> get props => <Object?>[
    order,
    action,
    returnable,
    unansweredRefund,
    needsCardActivityCheck,
  ];
}
