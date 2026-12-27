import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_modal_sheet.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_filter_chip.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_numeric_keypad.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/domain/financial/idr_formatter.dart';
import 'package:flutter/material.dart';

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
  static const int _maxDigits = 10;

  final TextEditingController _controller = TextEditingController();
  final ValueNotifier<String?> _validationError = ValueNotifier<String?>(null);
  String _rawDigits = '';

  @override
  void initState() {
    super.initState();
    _rawDigits = widget.initialAmountMinor >= 0 ? widget.initialAmountMinor.toString() : '';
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
    return IdrFormatter.format(parsed).replaceFirst('Rp ', '');
  }

  void _syncController() {
    final formatted = _formatDigits(_rawDigits);
    _controller.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  void _submit() {
    final raw = _controller.text.trim().replaceAll('.', '');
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
            TextField(
              key: const ValueKey<String>('custom-float-input'),
              controller: _controller,
              readOnly: true,
              keyboardType: TextInputType.none,
              enableInteractiveSelection: false,
              showCursor: false,
              scrollPadding: const EdgeInsets.only(bottom: 96),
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
