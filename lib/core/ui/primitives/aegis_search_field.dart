import 'dart:math' as math;

import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Styled `#FFFFFF` 12dp-radius search input with `#0071E3` focus ring,
/// clear action when non-empty, and optional trailing `48x48dp` QR/barcode
/// scan button per docs/ui-contract.md 2.1.
class AegisSearchField extends StatefulWidget {
  const AegisSearchField({
    super.key,
    this.controller,
    this.focusNode,
    this.hintText = 'Search items or SKU',
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.onScanTap,
    this.scanSemanticLabel = 'Scan barcode or QR code',
    this.height = 52,
    this.enabled = true,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final VoidCallback? onScanTap;
  final String scanSemanticLabel;
  final double height;
  final bool enabled;

  @override
  State<AegisSearchField> createState() => _AegisSearchFieldState();
}

class _AegisSearchFieldState extends State<AegisSearchField> {
  TextEditingController? _internalController;
  bool _hasText = false;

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
    _hasText = controller.text.isNotEmpty;
    controller.addListener(_handleTextChanged);
  }

  @override
  void didUpdateWidget(covariant AegisSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      final oldController = oldWidget.controller ?? _internalController;
      oldController?.removeListener(_handleTextChanged);
      final newController = _effectiveController;
      _hasText = newController.text.isNotEmpty;
      newController.addListener(_handleTextChanged);
    }
  }

  @override
  void dispose() {
    _effectiveController.removeListener(_handleTextChanged);
    _internalController?.dispose();
    super.dispose();
  }

  void _handleTextChanged() {
    final hasTextNow = _effectiveController.text.isNotEmpty;
    if (hasTextNow != _hasText) {
      setState(() {
        _hasText = hasTextNow;
      });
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

    const fieldBorder = OutlineInputBorder(
      borderRadius: AegisRadii.controlRadius,
      borderSide: BorderSide(color: AegisColors.outlineVariant),
    );
    const focusedBorder = OutlineInputBorder(
      borderRadius: AegisRadii.controlRadius,
      borderSide: BorderSide(color: AegisColors.primary, width: 1.5),
    );

    return Row(
      children: <Widget>[
        Expanded(
          child: SizedBox(
            height: effectiveHeight,
            child: TextField(
              key: const ValueKey<String>('aegis-search-field-input'),
              controller: _effectiveController,
              focusNode: widget.focusNode,
              enabled: widget.enabled,
              textInputAction: TextInputAction.search,
              onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurface),
              decoration: InputDecoration(
                hintText: widget.hintText,
                hintStyle: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant),
                filled: true,
                fillColor: AegisColors.surfaceContainer,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AegisSpacing.md,
                  vertical: AegisSpacing.sm,
                ),
                border: fieldBorder,
                enabledBorder: fieldBorder,
                disabledBorder: fieldBorder,
                focusedBorder: focusedBorder,
                prefixIcon: const Icon(Icons.search, size: 20, color: AegisColors.onSurfaceVariant),
                suffixIcon: _hasText
                    ? Semantics(
                        button: true,
                        label: 'Clear search',
                        excludeSemantics: true,
                        child: IconButton(
                          key: const ValueKey<String>('aegis-search-field-clear'),
                          onPressed: widget.enabled ? _handleClear : null,
                          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                          icon: const Icon(
                            Icons.close,
                            size: 18,
                            color: AegisColors.onSurfaceVariant,
                          ),
                        ),
                      )
                    : null,
              ),
            ),
          ),
        ),
        if (onScanTap != null) ...<Widget>[
          const SizedBox(width: AegisSpacing.sm),
          Semantics(
            button: true,
            enabled: widget.enabled,
            label: widget.scanSemanticLabel,
            excludeSemantics: true,
            child: Material(
              color: widget.enabled
                  ? AegisColors.primary
                  : AegisColors.primary.withValues(alpha: 0.4),
              borderRadius: AegisRadii.controlRadius,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const ValueKey<String>('aegis-search-field-scan'),
                onTap: widget.enabled ? onScanTap : null,
                borderRadius: AegisRadii.controlRadius,
                child: const SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(
                    child: Icon(Icons.qr_code_scanner, size: 22, color: AegisColors.onPrimary),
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
