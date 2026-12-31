import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_pressable.dart';
import 'package:pos/core/ui/primitives/pos_settings_group.dart';
import 'package:pos/domain/enums/app_language.dart';

class PosLanguagePicker extends StatelessWidget {
  const PosLanguagePicker({required this.selected, required this.onSelected, super.key});

  final AppLanguage selected;
  final ValueChanged<AppLanguage> onSelected;

  static Future<AppLanguage?> show(BuildContext context, {required AppLanguage selected}) {
    return PosModalSheet.present<AppLanguage>(
      context: context,
      builder: (sheetContext) => PosLanguagePicker(
        selected: selected,
        onSelected: (language) => Navigator.of(sheetContext).pop(language),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PosModalSheet(
      title: context.strings.common.language,
      maxWidth: PosModalSheet.minDialogWidth,
      child: PosSettingsGroup(
        children: <Widget>[
          for (final language in AppLanguage.values)
            _LanguageRow(
              language: language,
              isSelected: language == selected,
              onTap: () => onSelected(language),
            ),
        ],
      ),
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({required this.language, required this.isSelected, required this.onTap});

  final AppLanguage language;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Semantics(
      selected: isSelected,
      child: PosPressable(
        key: ValueKey<String>('language-option-${language.wireValue}'),
        semanticLabel: language.nativeName,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.sm),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    language.nativeName,
                    style: PosTypography.labelLg.copyWith(
                      color: isSelected ? accent : PosColors.onSurface,
                    ),
                  ),
                ),
                if (isSelected) Icon(LucideIcons.check, size: PosIconSize.lg, color: accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
