import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/core/ui/store_money_scope.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_refund_bounds_state.dart';

class SupervisorRefundBoundsField extends StatelessWidget {
  const SupervisorRefundBoundsField({
    required this.bounds,
    required this.controller,
    super.key,
    this.errorText,
  });

  final SupervisorRefundBounds bounds;
  final TextEditingController controller;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return PosTextField.currency(
      key: const ValueKey<String>('supervisor-refund-input'),
      controller: controller,
      labelText: context.strings.bootShift.refundField(
        context.formatMoney(bounds.maxRefundableMinor),
      ),
      errorText: errorText,
    );
  }
}
