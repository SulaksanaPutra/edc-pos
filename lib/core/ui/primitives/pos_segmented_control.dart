import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_count_badge.dart';

enum SegmentedSize { cashier, tab }

@immutable
final class SegmentOption<T> {
  const SegmentOption({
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
    return other is SegmentOption<T> &&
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

class PosSegmentedControl<T> extends StatelessWidget {
  const PosSegmentedControl({
    required this.options,
    required this.selectedValue,
    required this.onChanged,
    super.key,
    this.size = SegmentedSize.tab,
    this.semanticLabel,
  });

  final List<SegmentOption<T>> options;
  final T selectedValue;
  final ValueChanged<T> onChanged;
  final SegmentedSize size;
  final String? semanticLabel;

  double _trackHeightForSize(SegmentedSize value) {
    return switch (value) {
      SegmentedSize.cashier => 52,
      SegmentedSize.tab => 40,
    };
  }

  @override
  Widget build(BuildContext context) {
    final trackHeight = _trackHeightForSize(size);
    final labelStyle = switch (size) {
      SegmentedSize.cashier => PosTypography.labelLg,
      SegmentedSize.tab => PosTypography.labelMd,
    };

    final track = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Center(
        child: SizedBox(
          height: trackHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: PosColors.surfaceSubtle,
              borderRadius: Radii.controlRadius,
            ),
            child: Padding(
              padding: EdgeInsets.all(Spacing.xs),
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
                              borderRadius: Radii.smRadius,
                              splashFactory: NoSplash.splashFactory,
                              highlightColor: Colors.transparent,
                              child: AnimatedContainer(
                                duration: Motion.stateChange,
                                curve: Motion.stateChangeCurve,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? PosColors.surfaceContainer
                                      : PosColors.surfaceContainer.withValues(alpha: 0),
                                  borderRadius: Radii.smRadius,
                                  border: Border.all(
                                    color: isSelected
                                        ? PosColors.outlineVariant
                                        : PosColors.outlineVariant.withValues(alpha: 0),
                                  ),
                                ),
                                padding: EdgeInsets.symmetric(horizontal: Spacing.sm),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: <Widget>[
                                    if (optionIcon != null) ...<Widget>[
                                      Icon(
                                        optionIcon,
                                        size: PosIconSize.sm,
                                        color: PosColors.onSurface,
                                      ),
                                      SizedBox(width: Spacing.xs),
                                    ],
                                    Flexible(
                                      child: Text(
                                        option.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: labelStyle.copyWith(
                                          color: PosColors.onSurface,
                                          fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    if (optionBadge != null) ...<Widget>[
                                      SizedBox(width: Spacing.xs),
                                      PosCountBadge(
                                        label: optionBadge,
                                        tone: isSelected
                                            ? CountBadgeTone.primarySoft
                                            : CountBadgeTone.neutral,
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
