import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

enum AegisSwitchTone { primary, warning }

class AegisIosSwitch extends StatelessWidget {
  const AegisIosSwitch({
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    super.key,
    this.tone = AegisSwitchTone.primary,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String semanticLabel;
  final AegisSwitchTone tone;

  Color get _activeTrackColor => switch (tone) {
    AegisSwitchTone.primary => AegisColors.primary,
    AegisSwitchTone.warning => AegisColors.warning,
  };

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    final trackColor = value ? _activeTrackColor : AegisColors.outlineVariant;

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
          borderRadius: AegisRadii.pillRadius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? () => onChanged?.call(!value) : null,
            borderRadius: AegisRadii.pillRadius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Center(
                child: AnimatedContainer(
                  duration: AegisMotion.stateChange,
                  curve: AegisMotion.stateChangeCurve,
                  width: 48,
                  height: 28,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(color: trackColor, borderRadius: AegisRadii.pillRadius),
                  child: AnimatedAlign(
                    duration: AegisMotion.stateChange,
                    curve: AegisMotion.stateChangeCurve,
                    alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                    child: const SizedBox(
                      width: 24,
                      height: 24,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AegisColors.surfaceContainer,
                          borderRadius: AegisRadii.pillRadius,
                          border: Border.fromBorderSide(
                            BorderSide(color: AegisColors.outlineVariant),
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
