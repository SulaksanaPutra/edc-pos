import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_filter_chip.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_numeric_keypad.dart';
import 'package:pos/core/ui/primitives/pos_pressable.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/core/ui/store_money_scope.dart';
import 'package:pos/domain/financial/money_formatter.dart';

class OpeningFloatCard extends StatelessWidget {
  const OpeningFloatCard({
    required this.openingFloatMinor,
    required this.defaultFloatMinor,
    required this.priorDropMinor,
    required this.onSelectDefault,
    required this.onSelectPriorDrop,
    required this.onCustomFloatChanged,
    super.key,
  });

  final int openingFloatMinor;
  final int defaultFloatMinor;
  final int? priorDropMinor;
  final VoidCallback onSelectDefault;
  final VoidCallback onSelectPriorDrop;
  final ValueChanged<int> onCustomFloatChanged;

  Future<void> _openCustomFloatSheet(BuildContext context) async {
    final updated = await PosModalSheet.show<int>(
      context: context,
      title: context.strings.bootShift.editFloat,
      maxWidth: 480,
      child: _CustomFloatEditorForm(initialAmountMinor: openingFloatMinor),
    );
    if (updated != null && updated >= 0) {
      onCustomFloatChanged(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDefaultSelected = openingFloatMinor == defaultFloatMinor;
    final hasPriorDrop = priorDropMinor != null;
    final isPriorDropSelected =
        hasPriorDrop && !isDefaultSelected && openingFloatMinor == priorDropMinor;

    return PosInsetContainer(
      hasBorder: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            context.strings.bootShift.floatCaption,
            style: PosTypography.labelSm.copyWith(
              color: PosColors.onSurfaceVariant,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: Spacing.sm),
          PosPressable(
            key: const ValueKey<String>('opening-float-edit-tap'),
            semanticLabel: context.strings.bootShift.editFloatAmount,
            borderRadius: Radii.smRadius,
            onTap: () => _openCustomFloatSheet(context),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: PosCurrencyText(
                        amountMinor: openingFloatMinor,
                        style: PosTypography.headlineLg,
                      ),
                    ),
                    const Icon(LucideIcons.pencil, size: PosIconSize.md, color: PosColors.primary),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: Spacing.md),
          Wrap(
            spacing: Spacing.sm,
            runSpacing: Spacing.sm,
            children: <Widget>[
              PosFilterChip(
                key: const ValueKey<String>('float-preset-default'),
                label: context.strings.bootShift.defaultFloat(
                  context.formatMoney(defaultFloatMinor),
                ),
                selected: isDefaultSelected,
                size: PosFilterChipSize.compact,
                onSelected: (_) => onSelectDefault(),
              ),
              PosFilterChip(
                key: const ValueKey<String>('float-preset-prior-drop'),
                label: context.strings.bootShift.priorDrop,
                selected: isPriorDropSelected,
                size: PosFilterChipSize.compact,
                onSelected: hasPriorDrop ? (_) => onSelectPriorDrop() : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CustomFloatEditorForm extends StatefulWidget {
  const _CustomFloatEditorForm({required this.initialAmountMinor});

  final int initialAmountMinor;

  @override
  State<_CustomFloatEditorForm> createState() => _CustomFloatEditorFormState();
}

class _CustomFloatEditorFormState extends State<_CustomFloatEditorForm> {
  static const int _maxDigits = 10;

  final TextEditingController _controller = TextEditingController();
  final ValueNotifier<String?> _validationError = ValueNotifier<String?>(null);
  String _rawDigits = '';

  @override
  void initState() {
    super.initState();
    _rawDigits = widget.initialAmountMinor >= 0 ? widget.initialAmountMinor.toString() : '';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncController();
  }

  @override
  void dispose() {
    _controller.dispose();
    _validationError.dispose();
    super.dispose();
  }

  String _formatDigits(String rawDigits) {
    if (rawDigits.isEmpty) {
      return '';
    }
    final parsed = int.tryParse(rawDigits);
    if (parsed == null || parsed < 0) {
      return rawDigits;
    }
    return MoneyFormatter.formatNumber(parsed, context.storeMoney.currency);
  }

  void _syncController() {
    final formatted = _formatDigits(_rawDigits);
    _controller.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  void _submit() {
    final parsed = int.tryParse(_rawDigits);
    if (parsed == null || parsed < 0) {
      _validationError.value = context.strings.bootShift.floatInvalid;
      return;
    }
    Navigator.of(context).pop(parsed);
  }

  void _appendDigits(String digits) {
    if (!RegExp(r'^\d+$').hasMatch(digits)) {
      return;
    }
    final base = _rawDigits == '0' ? '' : _rawDigits;
    final normalized = '$base$digits'.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (normalized.length > _maxDigits) {
      return;
    }
    _rawDigits = normalized;
    _syncController();
    _validationError.value = null;
  }

  void _backspace() {
    if (_rawDigits.isEmpty) {
      return;
    }
    _rawDigits = _rawDigits.substring(0, _rawDigits.length - 1);
    _syncController();
    _validationError.value = null;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: _validationError,
      builder: (BuildContext context, String? errorText, Widget? child) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            PosTextField.currency(
              key: const ValueKey<String>('custom-float-input'),
              controller: _controller,
              labelText: context.strings.bootShift.floatField,
              errorText: errorText,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: Spacing.md),
            PosNumericKeypad(
              mode: KeypadMode.currencyGrid,
              spacing: Spacing.sm,
              onDigitPressed: _appendDigits,
              onBackspace: _backspace,
            ),
            const SizedBox(height: Spacing.lg),
            Row(
              children: <Widget>[
                Expanded(
                  child: PosSecondaryButton(
                    label: context.strings.common.cancel,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: Spacing.md),
                Expanded(
                  child: PosPrimaryButton(
                    key: const ValueKey<String>('custom-float-apply'),
                    label: context.strings.bootShift.applyFloat,
                    enableTapGuard: false,
                    onPressed: _submit,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
