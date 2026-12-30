import 'package:flutter/material.dart';
import 'package:pos/core/theme/pos_palette.dart';
import 'package:pos/core/theme/tokens.dart';

enum SwitchTone { primary, warning }

class PosIosSwitch extends StatelessWidget {
  const PosIosSwitch({
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    super.key,
    this.tone = SwitchTone.primary,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String semanticLabel;
  final SwitchTone tone;

  Color _activeTrackColor(PosPalette palette) => switch (tone) {
    SwitchTone.primary => palette.primary,
    SwitchTone.warning => palette.warning,
  };

  @override
  Widget build(BuildContext context) {
    final palette = context.posColors;
    final enabled = onChanged != null;
    final trackColor = value ? _activeTrackColor(palette) : palette.outlineVariant;

    return Semantics(
      toggled: value,
      enabled: enabled,
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : 0.4,
        child: Material(
          color: Colors.transparent,
          borderRadius: Radii.pillRadius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? () => onChanged?.call(!value) : null,
            borderRadius: Radii.pillRadius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Center(
                child: AnimatedContainer(
                  duration: Motion.stateChange,
                  curve: Motion.stateChangeCurve,
                  width: 48,
                  height: 28,
                  padding: const EdgeInsets.all(Spacing.xxs),
                  decoration: BoxDecoration(color: trackColor, borderRadius: Radii.pillRadius),
                  child: AnimatedAlign(
                    duration: Motion.stateChange,
                    curve: Motion.stateChangeCurve,
                    alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                    child: const SizedBox(
                      width: 24,
                      height: 24,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: PosColors.surfaceContainer,
                          borderRadius: Radii.pillRadius,
                          border: Border.fromBorderSide(
                            BorderSide(color: PosColors.outlineVariant),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
