import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_modal_sheet.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_filter_chip.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_numeric_keypad.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// `OPENING CASH FLOAT` inset card with integer IDR formatting, preset chips,
/// and tap-to-edit custom integer IDR modal rejecting negative/non-integer values.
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
  final int priorDropMinor;
  final VoidCallback onSelectDefault;
  final VoidCallback onSelectPriorDrop;
  final ValueChanged<int> onCustomFloatChanged;

  Future<void> _openCustomFloatSheet(BuildContext context) async {
    final updated = await AegisModalSheet.show<int>(
      context: context,
      title: 'Edit Opening Cash Float',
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
    final isPriorDropSelected = openingFloatMinor == priorDropMinor;

    return AegisInsetContainer(
      hasBorder: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            'OPENING CASH FLOAT',
            style: AegisTypography.labelSm.copyWith(
              color: AegisColors.onSurfaceVariant,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: AegisSpacing.sm),
          Semantics(
            button: true,
            label: 'Edit opening cash float amount',
            child: InkWell(
              key: const ValueKey<String>('opening-float-edit-tap'),
              borderRadius: AegisRadii.smRadius,
              onTap: () => _openCustomFloatSheet(context),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AegisSpacing.xs),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: AegisCurrencyText(
                          amountMinor: openingFloatMinor,
                          style: AegisTypography.headlineLg,
                        ),
                      ),
                      const Icon(Icons.edit_outlined, size: 18, color: AegisColors.primary),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AegisSpacing.md),
          Wrap(
            spacing: AegisSpacing.sm,
            runSpacing: AegisSpacing.sm,
            children: <Widget>[
              AegisFilterChip(
                key: const ValueKey<String>('float-preset-default'),
                label: 'Default Rp 1.5M',
                selected: isDefaultSelected,
                size: AegisFilterChipSize.compact,
                onSelected: (_) => onSelectDefault(),
              ),
              AegisFilterChip(
                key: const ValueKey<String>('float-preset-prior-drop'),
                label: 'Prior Drop',
                selected: isPriorDropSelected,
                size: AegisFilterChipSize.compact,
                onSelected: (_) => onSelectPriorDrop(),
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
  final TextEditingController _controller = TextEditingController();
  final ValueNotifier<String?> _validationError = ValueNotifier<String?>(null);

  @override
  void initState() {
    super.initState();
    _controller.text = widget.initialAmountMinor.toString();
  }

  @override
  void dispose() {
    _controller.dispose();
    _validationError.dispose();
    super.dispose();
  }

  void _submit() {
    final raw = _controller.text.trim();
    if (raw.isEmpty || !RegExp(r'^\d+$').hasMatch(raw)) {
      _validationError.value = 'Enter a whole non-negative IDR integer amount.';
      return;
    }
    final parsed = int.tryParse(raw);
    if (parsed == null || parsed < 0) {
      _validationError.value = 'Enter a whole non-negative IDR integer amount.';
      return;
    }
    Navigator.of(context).pop(parsed);
  }

  void _appendDigits(String digits) {
    final current = _controller.text.trim();
    final base = current == '0' ? '' : current;
    final next = '$base$digits';
    if (next.length > 10) {
      return;
    }
    _controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    _validationError.value = null;
  }

  void _backspace() {
    final current = _controller.text;
    if (current.isEmpty) {
      return;
    }
    final next = current.substring(0, current.length - 1);
    _controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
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
            TextField(
              key: const ValueKey<String>('custom-float-input'),
              controller: _controller,
              keyboardType: TextInputType.none,
              scrollPadding: const EdgeInsets.only(bottom: 96),
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.allow(RegExp(r'^[0-9.-]*$')),
              ],
              decoration: InputDecoration(
                labelText: 'Opening float (IDR)',
                prefixText: 'Rp ',
                errorText: errorText,
                border: const OutlineInputBorder(borderRadius: AegisRadii.controlRadius),
              ),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AegisSpacing.md),
            AegisNumericKeypad(
              mode: AegisKeypadMode.currencyGrid,
              spacing: AegisSpacing.sm,
              onDigitPressed: _appendDigits,
              onBackspace: _backspace,
            ),
            const SizedBox(height: AegisSpacing.lg),
            Row(
              children: <Widget>[
                Expanded(
                  child: AegisSecondaryButton(
                    label: 'Cancel',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: AegisSpacing.md),
                Expanded(
                  child: AegisPrimaryButton(
                    key: const ValueKey<String>('custom-float-apply'),
                    label: 'Apply Float',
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
