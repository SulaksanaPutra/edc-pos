import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_smooth_step_switcher.dart';
import 'package:pos/features/supervisor_console/application/reversal_outcome.dart';
import 'package:pos/features/supervisor_console/presentation/bloc/order_reversal_bloc.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/reversal_card_reference_form.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/reversal_progress.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/reversal_result.dart';

class OrderReversalSheet extends StatelessWidget {
  const OrderReversalSheet({required this.onFinished, super.key});

  final ValueChanged<ReversalOutcome> onFinished;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.supervisor;
    return BlocBuilder<OrderReversalBloc, OrderReversalState>(
      builder: (context, state) {
        final bloc = context.read<OrderReversalBloc>();
        final cardPart = state.cardPart;
        final outcome = state.outcome;
        final Widget step;
        if (cardPart != null) {
          step = ReversalCardReferenceForm(
            key: ValueKey<String>('reversal-card-${cardPart.leg?.id}'),
            part: cardPart,
            isVoid: bloc.plan.isVoid,
            isReferenceMissing: state.isReferenceMissing,
            onSubmitted: (reference) => bloc.add(OrderReversalCardReferenceEntered(reference)),
            onCancelled: () => bloc.add(const OrderReversalCardReferenceCancelled()),
          );
        } else if (outcome != null) {
          step = ReversalResult(
            key: const ValueKey<String>('reversal-result'),
            outcome: outcome,
            isVoid: bloc.plan.isVoid,
            onDone: () => onFinished(outcome),
          );
        } else {
          step = const ReversalProgress(key: ValueKey<String>('reversal-progress'));
        }
        return PosModalSheet(
          isBlocking: true,
          maxWidth: 520,
          title: cardPart != null
              ? strings.returnOnTerminal
              : (bloc.plan.isVoid ? strings.voidTransaction : strings.issueRefund),
          child: PosSmoothStepSwitcher(child: step),
        );
      },
    );
  }
}
