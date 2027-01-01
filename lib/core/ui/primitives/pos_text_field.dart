import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/store_money_scope.dart';
import 'package:pos/core/utils/currency_input_formatter.dart';
import 'package:pos/domain/financial/money_formatter.dart';

class PosTextField extends StatelessWidget {
  const PosTextField({
    required this.labelText,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.hintText,
    this.helperText,
    this.errorText,
    this.prefixText,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.showCursor,
    this.enableInteractiveSelection,
    this.isMonospace = false,
    this.keyboardType,
    this.textInputAction,
    this.autocorrect = true,
    this.textCapitalization = TextCapitalization.none,
    this.scrollPadding = const EdgeInsets.only(bottom: 96),
    this.onChanged,
    this.onSubmitted,
    super.key,
  }) : _showsCurrencyPrefix = false,
       _formatsCurrency = false,
       assert(
         controller == null || initialValue == null,
         'Cannot provide both controller and initialValue.',
       );

  const PosTextField.currency({
    required this.labelText,
    this.controller,
    this.focusNode,
    this.helperText,
    this.errorText,
    this.enabled = true,
    this.scrollPadding = const EdgeInsets.only(bottom: 96),
    this.onSubmitted,
    super.key,
  }) : initialValue = null,
       hintText = null,
       prefixText = null,
       _showsCurrencyPrefix = true,
       _formatsCurrency = false,
       readOnly = true,
       autofocus = false,
       showCursor = false,
       enableInteractiveSelection = false,
       isMonospace = false,
       keyboardType = TextInputType.none,
       textInputAction = null,
       autocorrect = false,
       textCapitalization = TextCapitalization.none,
       onChanged = null;

  const PosTextField.currencyInput({
    required this.labelText,
    required this.controller,
    required this.onChanged,
    this.focusNode,
    this.errorText,
    this.enabled = true,
    this.scrollPadding = const EdgeInsets.only(bottom: 96),
    super.key,
  }) : initialValue = null,
       hintText = null,
       helperText = null,
       prefixText = null,
       _showsCurrencyPrefix = true,
       _formatsCurrency = true,
       readOnly = false,
       autofocus = false,
       showCursor = null,
       enableInteractiveSelection = null,
       isMonospace = false,
       keyboardType = TextInputType.number,
       textInputAction = TextInputAction.done,
       autocorrect = false,
       textCapitalization = TextCapitalization.none,
       onSubmitted = null;

  final TextEditingController? controller;
  final String? initialValue;
  final FocusNode? focusNode;
  final String labelText;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final String? prefixText;
  final bool _showsCurrencyPrefix;
  final bool _formatsCurrency;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final bool? showCursor;
  final bool? enableInteractiveSelection;
  final bool isMonospace;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool autocorrect;
  final TextCapitalization textCapitalization;
  final EdgeInsets scrollPadding;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  static OutlineInputBorder get _defaultBorder => OutlineInputBorder(
    borderRadius: Radii.controlRadius,
    borderSide: BorderSide(color: PosColors.outlineVariant),
  );

  static OutlineInputBorder get _focusedBorder => OutlineInputBorder(
    borderRadius: Radii.controlRadius,
    borderSide: BorderSide(color: PosColors.primary, width: 1.5),
  );

  static OutlineInputBorder get _errorBorder => OutlineInputBorder(
    borderRadius: Radii.controlRadius,
    borderSide: BorderSide(color: PosColors.error, width: 1.5),
  );

  @override
  Widget build(BuildContext context) {
    final textStyle = isMonospace
        ? PosTypography.monoSm.copyWith(color: PosColors.onSurface)
        : PosTypography.bodyMd.copyWith(color: PosColors.onSurface);

    final decoration = InputDecoration(
      labelText: labelText,
      floatingLabelBehavior: FloatingLabelBehavior.auto,
      hintText: hintText,
      hintStyle: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
      helperText: helperText,
      helperStyle: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
      errorText: errorText,
      prefixText: _showsCurrencyPrefix
          ? MoneyFormatter.symbolPrefix(context.storeMoney.currency)
          : prefixText,
      filled: true,
      fillColor: PosColors.surfaceContainer,
      contentPadding: EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.md),
      constraints: const BoxConstraints(minHeight: 48),
      border: _defaultBorder,
      enabledBorder: _defaultBorder,
      disabledBorder: _defaultBorder,
      focusedBorder: _focusedBorder,
      errorBorder: _errorBorder,
      focusedErrorBorder: _errorBorder,
    );

    if (initialValue != null) {
      return TextFormField(
        initialValue: initialValue,
        focusNode: focusNode,
        enabled: enabled,
        readOnly: readOnly,
        autofocus: autofocus,
        showCursor: showCursor,
        enableInteractiveSelection: enableInteractiveSelection,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        autocorrect: autocorrect,
        enableSuggestions: autocorrect,
        textCapitalization: textCapitalization,
        scrollPadding: scrollPadding,
        style: textStyle,
        decoration: decoration,
        onChanged: onChanged,
        onFieldSubmitted: onSubmitted,
      );
    }

    return TextField(
      controller: controller,
      inputFormatters: _formatsCurrency
          ? <TextInputFormatter>[CurrencyInputFormatter(context.storeMoney.currency)]
          : null,
      focusNode: focusNode,
      enabled: enabled,
      readOnly: readOnly,
      showCursor: showCursor,
      enableInteractiveSelection: enableInteractiveSelection,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autocorrect: autocorrect,
      enableSuggestions: autocorrect,
      textCapitalization: textCapitalization,
      scrollPadding: scrollPadding,
      style: textStyle,
      decoration: decoration,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
    );
  }
}
