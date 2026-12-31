import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/pos_palette.dart';
import 'package:pos/core/theme/tokens.dart';

class PosSearchField extends StatefulWidget {
  const PosSearchField({
    super.key,
    this.controller,
    this.focusNode,
    this.hintText,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.onScanTap,
    this.scanButtonKey = const ValueKey<String>('pos-search-field-scan'),
    this.scanSemanticLabel,
    this.height = 52,
    this.enabled = true,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final VoidCallback? onScanTap;
  final Key scanButtonKey;
  final String? scanSemanticLabel;
  final double height;
  final bool enabled;

  @override
  State<PosSearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<PosSearchField> {
  TextEditingController? _internalController;
  final ValueNotifier<bool> _hasText = ValueNotifier<bool>(false);

  TextEditingController get _effectiveController {
    final external = widget.controller;
    if (external != null) {
      return external;
    }
    final existing = _internalController;
    if (existing != null) {
      return existing;
    }
    final created = TextEditingController();
    _internalController = created;
    return created;
  }

  @override
  void initState() {
    super.initState();
    final controller = _effectiveController;
    _hasText.value = controller.text.isNotEmpty;
    controller.addListener(_handleTextChanged);
  }

  @override
  void didUpdateWidget(covariant PosSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      final oldController = oldWidget.controller ?? _internalController;
      oldController?.removeListener(_handleTextChanged);
      final newController = _effectiveController;
      _hasText.value = newController.text.isNotEmpty;
      newController.addListener(_handleTextChanged);
    }
  }

  @override
  void dispose() {
    _effectiveController.removeListener(_handleTextChanged);
    _internalController?.dispose();
    _hasText.dispose();
    super.dispose();
  }

  void _handleTextChanged() {
    final hasTextNow = _effectiveController.text.isNotEmpty;
    if (hasTextNow != _hasText.value) {
      _hasText.value = hasTextNow;
    }
  }

  void _handleClear() {
    _effectiveController.clear();
    widget.onChanged?.call('');
    widget.onClear?.call();
  }

  @override
  Widget build(BuildContext context) {
    final onScanTap = widget.onScanTap;
    final effectiveHeight = math.max<double>(48, widget.height);

    final palette = context.posColors;
    const fieldBorder = OutlineInputBorder(
      borderRadius: Radii.controlRadius,
      borderSide: BorderSide(color: PosColors.outlineVariant),
    );
    final focusedBorder = OutlineInputBorder(
      borderRadius: Radii.controlRadius,
      borderSide: BorderSide(color: palette.primary, width: 1.5),
    );

    return Row(
      children: <Widget>[
        Expanded(
          child: SizedBox(
            height: effectiveHeight,
            child: TextField(
              key: const ValueKey<String>('pos-search-field-input'),
              controller: _effectiveController,
              focusNode: widget.focusNode,
              enabled: widget.enabled,
              textInputAction: TextInputAction.search,
              onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
              decoration: InputDecoration(
                hintText: widget.hintText ?? context.strings.common.searchItemsHint,
                hintStyle: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
                filled: true,
                fillColor: PosColors.surfaceContainer,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: Spacing.md,
                  vertical: Spacing.sm,
                ),
                border: fieldBorder,
                enabledBorder: fieldBorder,
                disabledBorder: fieldBorder,
                focusedBorder: focusedBorder,
                prefixIcon: const Icon(
                  LucideIcons.search,
                  size: PosIconSize.lg,
                  color: PosColors.onSurfaceVariant,
                ),
                suffixIcon: ValueListenableBuilder<bool>(
                  valueListenable: _hasText,
                  builder: (context, hasText, _) {
                    if (!hasText) {
                      return const SizedBox.shrink();
                    }
                    return Semantics(
                      button: true,
                      label: context.strings.common.clearSearch,
                      excludeSemantics: true,
                      child: IconButton(
                        key: const ValueKey<String>('pos-search-field-clear'),
                        onPressed: widget.enabled ? _handleClear : null,
                        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                        icon: const Icon(
                          LucideIcons.x,
                          size: PosIconSize.md,
                          color: PosColors.onSurfaceVariant,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        if (onScanTap != null) ...<Widget>[
          const SizedBox(width: Spacing.sm),
          Semantics(
            button: true,
            enabled: widget.enabled,
            label: widget.scanSemanticLabel ?? context.strings.common.scanCode,
            excludeSemantics: true,
            child: Material(
              color: widget.enabled ? palette.primary : palette.primary.withValues(alpha: 0.4),
              borderRadius: Radii.controlRadius,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: widget.scanButtonKey,
                onTap: widget.enabled ? onScanTap : null,
                borderRadius: Radii.controlRadius,
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(
                    child: Icon(
                      LucideIcons.scanQrCode,
                      size: PosIconSize.xl,
                      color: palette.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
