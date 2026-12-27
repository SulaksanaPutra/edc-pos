import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_count_badge.dart';
import 'package:flutter/material.dart';

/// Height variants for [AegisSegmentedControl].
enum AegisSegmentedSize {
  /// `52dp` cashier mode switcher (e.g., Catalog / Keypad on 02A).
  cashier,

  /// `40dp` visual tab bar with a `48dp` minimum interactive hit target.
  tab,
}

/// Option descriptor for [AegisSegmentedControl].
@immutable
final class AegisSegmentOption<T> {
  const AegisSegmentOption({
    required this.value,
    required this.label,
    this.itemKey,
    this.icon,
    this.badgeText,
    this.semanticLabel,
  });

  final T value;
  final String label;
  final Key? itemKey;
  final IconData? icon;
  final String? badgeText;
  final String? semanticLabel;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is AegisSegmentOption<T> &&
        other.value == value &&
        other.label == label &&
        other.itemKey == itemKey &&
        other.icon == icon &&
        other.badgeText == badgeText &&
        other.semanticLabel == semanticLabel;
  }

  @override
  int get hashCode => Object.hash(value, label, itemKey, icon, badgeText, semanticLabel);
}

/// Generic segmented tab control per `docs/ui-contract.md` Section 2.1.
///
/// Renders a `#EFEFF4` track with a bordered `#FFFFFF` active pill and exposes
/// accurate `Semantics(selected: ...)` state on every segment.
class AegisSegmentedControl<T> extends StatelessWidget {
  const AegisSegmentedControl({
    required this.options,
    required this.selectedValue,
    required this.onChanged,
    super.key,
    this.size = AegisSegmentedSize.tab,
    this.semanticLabel,
  });

  final List<AegisSegmentOption<T>> options;
  final T selectedValue;
  final ValueChanged<T> onChanged;
  final AegisSegmentedSize size;
  final String? semanticLabel;

  double _trackHeightForSize(AegisSegmentedSize value) {
    return switch (value) {
      AegisSegmentedSize.cashier => 52,
      AegisSegmentedSize.tab => 40,
    };
  }

  @override
  Widget build(BuildContext context) {
    final trackHeight = _trackHeightForSize(size);
    final labelStyle = switch (size) {
      AegisSegmentedSize.cashier => AegisTypography.labelLg,
      AegisSegmentedSize.tab => AegisTypography.labelMd,
    };

    final track = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Center(
        child: SizedBox(
          height: trackHeight,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: AegisColors.surfaceSubtle,
              borderRadius: AegisRadii.controlRadius,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AegisSpacing.xs),
              child: Row(
                children: options
                    .map((option) {
                      final isSelected = option.value == selectedValue;
                      final optionIcon = option.icon;
                      final optionBadge = option.badgeText;

                      return Expanded(
                        child: Semantics(
                          selected: isSelected,
                          button: true,
                          enabled: true,
                          label: option.semanticLabel ?? option.label,
                          excludeSemantics: true,
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              key: option.itemKey,
                              onTap: () => onChanged(option.value),
                              borderRadius: AegisRadii.smRadius,
                              child: AnimatedContainer(
                                duration: AegisMotion.stateChange,
                                curve: AegisMotion.stateChangeCurve,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AegisColors.surfaceContainer
                                      : Colors.transparent,
                                  borderRadius: AegisRadii.smRadius,
                                  border: isSelected
                                      ? Border.all(color: AegisColors.outlineVariant)
                                      : null,
                                ),
                                padding: const EdgeInsets.symmetric(horizontal: AegisSpacing.sm),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: <Widget>[
                                    if (optionIcon != null) ...<Widget>[
                                      Icon(optionIcon, size: 16, color: AegisColors.onSurface),
                                      const SizedBox(width: AegisSpacing.xs),
                                    ],
                                    Flexible(
                                      child: Text(
                                        option.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: labelStyle.copyWith(
                                          color: AegisColors.onSurface,
                                          fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    if (optionBadge != null) ...<Widget>[
                                      const SizedBox(width: AegisSpacing.xs),
                                      AegisCountBadge(
                                        label: optionBadge,
                                        tone: isSelected
                                            ? AegisCountBadgeTone.primarySoft
                                            : AegisCountBadgeTone.neutral,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    })
                    .toList(growable: false),
              ),
            ),
          ),
        ),
      ),
    );

    final groupLabel = semanticLabel;
    if (groupLabel == null) {
      return track;
    }

    return Semantics(label: groupLabel, container: true, child: track);
  }
}
