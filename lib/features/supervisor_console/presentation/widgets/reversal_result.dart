import 'package:flutter/material.dart';
import 'package:pos/core/copy/payment_method_labels.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/features/supervisor_console/application/reversal_outcome.dart';
import 'package:pos/features/supervisor_console/application/reversal_part.dart';
import 'package:pos/features/supervisor_console/application/reversal_problem.dart';

class ReversalResult extends StatelessWidget {
  const ReversalResult({
    required this.outcome,
    required this.isVoid,
    required this.onDone,
    super.key,
  });

  final ReversalOutcome outcome;
  final bool isVoid;
  final VoidCallback onDone;

  String _labelFor(BuildContext context, ReversalPart part) {
    final strings = context.strings.supervisor;
    final leg = part.leg;
    if (leg == null) {
      return strings.returnedAsCredit;
    }
    return part.isCash ? strings.handBackCash : context.strings.common.tender(leg.tenderType);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.supervisor;
    final problem = outcome.problem;
    final successTitle = isVoid ? strings.saleVoided : strings.saleRefunded;
    final problemTitle = outcome.returned.isEmpty
        ? strings.moneyNotReturned
        : strings.moneyPartlyReturned;
    final title = problem == null ? successTitle : problemTitle;
    final message = switch (problem) {
      null => strings.saleReversedMessage,
      ReversalProblem.bankUnconfirmed => strings.bankUnconfirmed,
      ReversalProblem.bankRefused => strings.bankRefused,
      ReversalProblem.cardNotConfirmed => strings.cardNotConfirmed,
      ReversalProblem.notAllowed => strings.reversalNotAllowed,
      ReversalProblem.notSaved => strings.reversalNotSaved,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        PosCalloutBanner(
          tone: problem == null ? CalloutTone.success : CalloutTone.warning,
          title: title,
          message: message,
          isLiveRegion: true,
        ),
        for (final part in outcome.returned) ...<Widget>[
          SizedBox(height: Spacing.md),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  _labelFor(context, part),
                  style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
                ),
              ),
              SizedBox(width: Spacing.md),
              PosCurrencyText(
                amountMinor: part.amount.minor,
                style: PosTypography.labelLg.copyWith(color: PosColors.onSurface),
              ),
            ],
          ),
        ],
        SizedBox(height: Spacing.lg),
        PosPrimaryButton(
          key: const ValueKey<String>('reversal-done-btn'),
          label: context.strings.common.done,
          onPressed: onDone,
        ),
      ],
    );
  }
}
