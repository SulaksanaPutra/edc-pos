import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/anchored_popover.dart';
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

  Future<void> _openPicker(BuildContext context) async {
    if (operators.isEmpty) {
      return;
    }
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null) {
      return;
    }
    final anchorRect = renderBox.localToGlobal(Offset.zero) & renderBox.size;
    final picked = await AnchoredPopover.show<Operator>(
      context: context,
      anchorRect: anchorRect,
      width: anchorRect.width.clamp(
        AnchoredPopover.minPopoverWidth,
        AnchoredPopover.maxPopoverWidth,
      ),
      padding: const EdgeInsets.all(Spacing.sm),
      closeSemanticLabel: 'Close operator list',
      child: Builder(
        builder: (popoverContext) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (var i = 0; i < operators.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: Spacing.xs),
              _OperatorOptionRow(
                operator: operators[i],
                isSelected: operators[i].id == selected?.id,
                onTap: () => Navigator.of(popoverContext).pop(operators[i]),
              ),
            ],
          ],
        ),
      ),
    );
    if (picked != null && picked.id != selected?.id) {
      onSelected(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = selected;
    final hasOperators = operators.isNotEmpty;

    return Semantics(
      button: true,
      enabled: hasOperators,
      label: active == null
          ? 'Select operator'
          : 'Operator ${active.displayName}, ${_operatorRoleLabel(active.role)}',
      child: Material(
        color: PosColors.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: Radii.controlRadius,
          side: BorderSide(color: PosColors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: hasOperators ? () => _openPicker(context) : null,
          borderRadius: Radii.controlRadius,
          hoverColor: PosColors.surfaceSubtle,
          splashColor: PosColors.surfaceSubtle,
          highlightColor: PosColors.surfaceSubtle,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.sm),
              child: Row(
                children: <Widget>[
                  if (active != null) ...<Widget>[
                    _OperatorAvatar(
                      name: active.displayName,
                      backgroundColor: PosColors.primaryContainer,
                      foregroundColor: PosColors.onPrimaryContainer,
                    ),
                    const SizedBox(width: Spacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            active.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: PosTypography.labelLg.copyWith(color: PosColors.onSurface),
                          ),
                          Text(
                            _operatorRoleLabel(active.role),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: PosTypography.labelSm.copyWith(
                              color: PosColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else
                    Expanded(
                      child: Text(
                        'Select operator',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
                      ),
                    ),
                  const SizedBox(width: Spacing.sm),
                  const Icon(
                    LucideIcons.chevronDown,
                    size: PosIconSize.md,
                    color: PosColors.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OperatorOptionRow extends StatelessWidget {
  const _OperatorOptionRow({required this.operator, required this.isSelected, required this.onTap});

  final Operator operator;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final background = isSelected ? PosColors.primaryContainer : Colors.transparent;
    final titleColor = isSelected ? PosColors.onPrimaryContainer : PosColors.onSurface;
    final subtitleColor = isSelected ? PosColors.onPrimaryContainer : PosColors.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${operator.displayName}, ${_operatorRoleLabel(operator.role)}',
      child: Material(
        color: background,
        surfaceTintColor: Colors.transparent,
        borderRadius: Radii.controlRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: Radii.controlRadius,
          hoverColor: isSelected ? PosColors.primaryContainer : PosColors.surfaceSubtle,
          splashColor: PosColors.surfaceSubtle,
          highlightColor: PosColors.surfaceSubtle,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.sm),
              child: Row(
                children: <Widget>[
                  _OperatorAvatar(
                    name: operator.displayName,
                    backgroundColor: isSelected
                        ? PosColors.surfaceContainer
                        : PosColors.surfaceSubtle,
                    foregroundColor: isSelected
                        ? PosColors.onPrimaryContainer
                        : PosColors.onSurfaceVariant,
                  ),
                  const SizedBox(width: Spacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          operator.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PosTypography.labelLg.copyWith(color: titleColor),
                        ),
                        Text(
                          _operatorRoleLabel(operator.role),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PosTypography.labelSm.copyWith(color: subtitleColor),
                        ),
                      ],
                    ),
                  ),
                  if (isSelected) ...<Widget>[
                    const SizedBox(width: Spacing.sm),
                    const Icon(
                      LucideIcons.check,
                      size: PosIconSize.md,
                      color: PosColors.onPrimaryContainer,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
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

String _operatorRoleLabel(OperatorRole role) {
  return switch (role) {
    OperatorRole.cashier => 'Cashier',
    OperatorRole.seniorCashier => 'Senior Cashier',
    OperatorRole.supervisor => 'Supervisor',
  };
}
