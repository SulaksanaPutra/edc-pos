import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/boot_shift_strings.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_select_field.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/enums/operator_role.dart';

class OperatorSelectField extends StatelessWidget {
  const OperatorSelectField({
    required this.operators,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final List<Operator> operators;
  final Operator? selected;
  final ValueChanged<Operator> onSelected;

  @override
  Widget build(BuildContext context) {
    final active = selected;
    return PosSelectField<String>(
      value: active?.id,
      placeholder: context.strings.bootShift.selectOperator,
      semanticLabel: active == null
          ? context.strings.bootShift.selectOperator
          : context.strings.bootShift.operatorNamed(
              active.displayName,
              _operatorRoleLabel(context.strings.bootShift, active.role),
            ),
      closeSemanticLabel: context.strings.bootShift.closeOperatorList,
      options: <PosSelectOption<String>>[
        for (final operator in operators)
          PosSelectOption<String>(
            value: operator.id,
            label: operator.displayName,
            subtitle: _operatorRoleLabel(context.strings.bootShift, operator.role),
            leading: _OperatorAvatar(
              name: operator.displayName,
              backgroundColor: operator.id == active?.id
                  ? PosColors.primaryContainer
                  : PosColors.surfaceSubtle,
              foregroundColor: operator.id == active?.id
                  ? PosColors.onPrimaryContainer
                  : PosColors.onSurfaceVariant,
            ),
            selectedLeading: _OperatorAvatar(
              name: operator.displayName,
              backgroundColor: PosColors.surfaceContainer,
              foregroundColor: PosColors.onPrimaryContainer,
            ),
          ),
      ],
      onChanged: (pickedId) {
        for (final operator in operators) {
          if (operator.id == pickedId) {
            onSelected(operator);
            return;
          }
        }
      },
    );
  }
}

class _OperatorAvatar extends StatelessWidget {
  const _OperatorAvatar({
    required this.name,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String name;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 16,
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      child: Text(
        _operatorInitials(name),
        style: PosTypography.labelSm.copyWith(color: foregroundColor),
      ),
    );
  }
}

String _operatorInitials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
  if (parts.isEmpty) {
    return '?';
  }
  if (parts.length == 1) {
    return parts.first.substring(0, 1).toUpperCase();
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

String _operatorRoleLabel(BootShiftStrings strings, OperatorRole role) {
  return switch (role) {
    OperatorRole.staff => strings.roleStaff,
    OperatorRole.supervisor => strings.roleSupervisor,
    OperatorRole.guest => strings.roleGuest,
    OperatorRole.reseller => strings.roleReseller,
  };
}
