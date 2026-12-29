import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';

class PosSelectOption<T> {
  const PosSelectOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.leading,
    this.selectedLeading,
    this.enabled = true,
  });

  final T value;
  final String label;
  final String? subtitle;
  final Widget? leading;
  final Widget? selectedLeading;
  final bool enabled;
}

class PosSelectField<T> extends StatefulWidget {
  const PosSelectField({
    required this.options,
    required this.value,
    required this.onChanged,
    this.labelText,
    this.placeholder = 'Select an option',
    this.enabled = true,
    this.semanticLabel,
    this.closeSemanticLabel = 'Close options',
    this.maxMenuHeight = 320,
    super.key,
  });

  final List<PosSelectOption<T>> options;
  final T? value;
  final ValueChanged<T>? onChanged;
  final String? labelText;
  final String placeholder;
  final bool enabled;
  final String? semanticLabel;
  final String closeSemanticLabel;
  final double maxMenuHeight;

  @override
  State<PosSelectField<T>> createState() => _PosSelectFieldState<T>();
}

class _PosSelectFieldState<T> extends State<PosSelectField<T>> {
  final GlobalKey _triggerKey = GlobalKey();
  bool _isOpen = false;

  PosSelectOption<T>? get _selectedOption {
    final current = widget.value;
    if (current == null) {
      return null;
    }
    for (final option in widget.options) {
      if (option.value == current) {
        return option;
      }
    }
    return null;
  }

  bool get _isInteractive =>
      widget.enabled && widget.onChanged != null && widget.options.isNotEmpty;

  Future<void> _openMenu() async {
    if (!_isInteractive || _isOpen) {
      return;
    }
    final renderBox = _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) {
      return;
    }
    final anchorRect = renderBox.localToGlobal(Offset.zero) & renderBox.size;
    final viewport = MediaQuery.sizeOf(context);
    final spaceBelow = viewport.height - anchorRect.bottom - Spacing.xs - Spacing.lg;
    final spaceAbove = anchorRect.top - Spacing.xs - Spacing.lg;
    final openAbove = spaceBelow < 160 && spaceAbove > spaceBelow;

    setState(() => _isOpen = true);
    final picked = await showGeneralDialog<T>(
      context: context,
      barrierLabel: widget.closeSemanticLabel,
      barrierColor: Colors.transparent,
      transitionDuration: Motion.surfaceEnter,
      pageBuilder: (dialogContext, _, _) => _PosSelectMenu<T>(
        anchorRect: anchorRect,
        openAbove: openAbove,
        maxMenuHeight: widget.maxMenuHeight,
        options: widget.options,
        selectedValue: widget.value,
        onSelected: (selected) => Navigator.of(dialogContext).pop(selected),
        onDismiss: () => Navigator.of(dialogContext).maybePop(),
      ),
      transitionBuilder: (dialogContext, animation, _, dialogChild) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Motion.surfaceEnterCurve,
          reverseCurve: Motion.surfaceExitCurve,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            alignment: openAbove ? Alignment.bottomCenter : Alignment.topCenter,
            scale: Tween<double>(begin: 0.97, end: 1).animate(curved),
            child: dialogChild,
          ),
        );
      },
    );
    if (!mounted) {
      return;
    }
    setState(() => _isOpen = false);
    if (picked != null && picked != widget.value) {
      widget.onChanged?.call(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _selectedOption;
    final labelText = widget.labelText;
    final resolvedSemanticLabel =
        widget.semanticLabel ??
        (active == null
            ? (labelText ?? widget.placeholder)
            : (active.subtitle != null ? '${active.label}, ${active.subtitle}' : active.label));

    final trigger = Semantics(
      button: true,
      enabled: _isInteractive,
      label: resolvedSemanticLabel,
      child: Material(
        key: _triggerKey,
        color: PosColors.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.controlRadius,
          side: BorderSide(
            color: _isOpen ? PosColors.primary : PosColors.outlineVariant,
            width: _isOpen ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _isInteractive ? _openMenu : null,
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
                    if (active.leading != null) ...<Widget>[
                      active.leading!,
                      const SizedBox(width: Spacing.sm),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            active.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: PosTypography.labelLg.copyWith(
                              color: _isInteractive
                                  ? PosColors.onSurface
                                  : PosColors.onSurfaceVariant,
                            ),
                          ),
                          if (active.subtitle != null)
                            Text(
                              active.subtitle!,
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
                        widget.placeholder,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
                      ),
                    ),
                  const SizedBox(width: Spacing.sm),
                  AnimatedRotation(
                    turns: _isOpen ? 0.5 : 0,
                    duration: Motion.stateChange,
                    curve: Motion.stateChangeCurve,
                    child: const Icon(
                      LucideIcons.chevronDown,
                      size: PosIconSize.md,
                      color: PosColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (labelText == null) {
      return trigger;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          labelText,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: PosTypography.labelSm.copyWith(color: PosColors.onSurfaceVariant),
        ),
        const SizedBox(height: Spacing.xs),
        trigger,
      ],
    );
  }
}

class _PosSelectMenu<T> extends StatelessWidget {
  const _PosSelectMenu({
    required this.anchorRect,
    required this.openAbove,
    required this.maxMenuHeight,
    required this.options,
    required this.selectedValue,
    required this.onSelected,
    required this.onDismiss,
  });

  final Rect anchorRect;
  final bool openAbove;
  final double maxMenuHeight;
  final List<PosSelectOption<T>> options;
  final T? selectedValue;
  final ValueChanged<T> onSelected;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final viewport = MediaQuery.sizeOf(context);
    const edgeMargin = Spacing.lg;
    final maxAllowedWidth = (viewport.width - (edgeMargin * 2)).clamp(0.0, viewport.width);
    final menuWidth = anchorRect.width.clamp(0.0, maxAllowedWidth);
    final maxLeft = (viewport.width - menuWidth - edgeMargin).clamp(edgeMargin, viewport.width);
    final left = anchorRect.left.clamp(edgeMargin, maxLeft);

    final availableHeight = openAbove
        ? (anchorRect.top - Spacing.xs - edgeMargin)
        : (viewport.height - anchorRect.bottom - Spacing.xs - edgeMargin);
    final resolvedMaxHeight = availableHeight.clamp(120.0, maxMenuHeight);

    final menuCard = GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: () {},
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: resolvedMaxHeight),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: PosColors.surfaceContainer,
            borderRadius: Radii.cardRadius,
            border: Border.all(color: PosColors.outlineVariant),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: PosColors.onSurface.withValues(alpha: 0.1),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: Radii.cardRadius,
            child: Material(
              color: PosColors.surfaceContainer,
              surfaceTintColor: Colors.transparent,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(Spacing.sm),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (var i = 0; i < options.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(height: Spacing.xs),
                      _PosSelectOptionRow<T>(
                        option: options[i],
                        isSelected: options[i].value == selectedValue,
                        onTap: options[i].enabled ? () => onSelected(options[i].value) : null,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            excludeFromSemantics: true,
            onTap: onDismiss,
          ),
        ),
        if (openAbove)
          Positioned(
            left: left,
            bottom: viewport.height - anchorRect.top + Spacing.xs,
            width: menuWidth,
            child: menuCard,
          )
        else
          Positioned(
            left: left,
            top: anchorRect.bottom + Spacing.xs,
            width: menuWidth,
            child: menuCard,
          ),
      ],
    );
  }
}

class _PosSelectOptionRow<T> extends StatelessWidget {
  const _PosSelectOptionRow({required this.option, required this.isSelected, required this.onTap});

  final PosSelectOption<T> option;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = option.enabled;
    final background = isSelected ? PosColors.primaryContainer : Colors.transparent;
    final titleColor = !enabled
        ? PosColors.onSurfaceVariant
        : (isSelected ? PosColors.onPrimaryContainer : PosColors.onSurface);
    final subtitleColor = isSelected ? PosColors.onPrimaryContainer : PosColors.onSurfaceVariant;
    final leading = isSelected ? (option.selectedLeading ?? option.leading) : option.leading;

    return Semantics(
      button: true,
      enabled: enabled,
      selected: isSelected,
      label: option.subtitle != null ? '${option.label}, ${option.subtitle}' : option.label,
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
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.sm),
              child: Row(
                children: <Widget>[
                  if (leading != null) ...<Widget>[leading, const SizedBox(width: Spacing.sm)],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          option.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PosTypography.labelLg.copyWith(color: titleColor),
                        ),
                        if (option.subtitle != null)
                          Text(
                            option.subtitle!,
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
