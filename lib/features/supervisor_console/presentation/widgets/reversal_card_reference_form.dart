import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/core/ui/store_money_scope.dart';
import 'package:pos/features/supervisor_console/application/reversal_part.dart';

class ReversalCardReferenceForm extends StatefulWidget {
  const ReversalCardReferenceForm({
    required this.part,
    required this.isVoid,
    required this.isReferenceMissing,
    required this.onSubmitted,
    required this.onCancelled,
    super.key,
  });

  final ReversalPart part;
  final bool isVoid;
  final bool isReferenceMissing;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onCancelled;

  @override
  State<ReversalCardReferenceForm> createState() => _ReversalCardReferenceFormState();
}

class _ReversalCardReferenceFormState extends State<ReversalCardReferenceForm> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.supervisor;
    final amount = context.formatMoney(widget.part.amount.minor);
    final card = widget.part.leg?.maskedPan ?? context.strings.common.edcCard;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          widget.isVoid
              ? strings.voidOnTerminal(amount, card)
              : strings.refundOnTerminal(amount, card),
          style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
        ),
        SizedBox(height: Spacing.lg),
        PosTextField(
          key: const ValueKey<String>('reversal-card-reference-input'),
          controller: _controller,
          labelText: strings.terminalReference,
          errorText: widget.isReferenceMissing ? strings.terminalReferenceRequired : null,
          isMonospace: true,
          autocorrect: false,
          textCapitalization: TextCapitalization.characters,
          textInputAction: TextInputAction.done,
          onSubmitted: widget.onSubmitted,
        ),
        SizedBox(height: Spacing.lg),
        Row(
          children: <Widget>[
            Expanded(
              child: PosSecondaryButton(
                key: const ValueKey<String>('reversal-card-cancel-btn'),
                label: context.strings.common.cancel,
                onPressed: widget.onCancelled,
              ),
            ),
            SizedBox(width: Spacing.md),
            Expanded(
              child: PosPrimaryButton(
                key: const ValueKey<String>('reversal-card-confirm-btn'),
                label: strings.confirmReturn,
                onPressed: () => widget.onSubmitted(_controller.text),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
