import 'package:flutter/material.dart';
import 'package:pos/core/copy/payment_method_labels.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_numeric_keypad.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_select_field.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/core/ui/store_money_scope.dart';
import 'package:pos/core/utils/digit_entry.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/financial/money_formatter.dart';
import 'package:pos/features/payment_execution/application/checkout_staging_calculator.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_state.dart';

class SplitComposerPane extends StatefulWidget {
  const SplitComposerPane({
    required this.state,
    required this.totalsSummary,
    required this.onAddLeg,
    super.key,
  });

  final CheckoutStagingState state;
  final Widget totalsSummary;
  final void Function(TenderType tenderType, int amountMinor) onAddLeg;

  @override
  State<SplitComposerPane> createState() => _SplitComposerPaneState();
}

class _SplitComposerPaneState extends State<SplitComposerPane> {
  static const int _maxDigits = 10;

  static const List<TenderType> _supportedMethods = <TenderType>[
    TenderType.cash,
    TenderType.qris,
    TenderType.virtualAccount,
    TenderType.edcCard,
  ];

  final TextEditingController _amountController = TextEditingController();
  final ValueNotifier<TenderType> _selectedTender = ValueNotifier<TenderType>(TenderType.cash);
  final ValueNotifier<int> _enteredAmount = ValueNotifier<int>(0);
  String _rawDigits = '0';
  int? _lastSyncedRemainingMinor;
  bool _isPrefilled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncComposerFromState(widget.state);
  }

  @override
  void didUpdateWidget(covariant SplitComposerPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncComposerFromState(widget.state);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _selectedTender.dispose();
    _enteredAmount.dispose();
    super.dispose();
  }

  bool _isMethodAvailable(CheckoutStagingState state, TenderType type) {
    final railAvailable = state.railAvailability[type]?.isAvailable ?? true;
    return switch (type) {
      TenderType.cash => railAvailable,
      TenderType.edcCard => railAvailable,
      TenderType.qris => state.isOnline && railAvailable,
      TenderType.virtualAccount => state.isOnline && railAvailable,
    };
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

  void _syncAmountController() {
    final formatted = _formatDigits(_rawDigits);
    _amountController.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
    _enteredAmount.value = int.tryParse(_rawDigits) ?? 0;
  }

  void _setAmountMinor(int amountMinor) {
    _rawDigits = amountMinor > 0 ? amountMinor.toString() : '0';
    _syncAmountController();
  }

  void _appendDigits(String digits) {
    final normalized = DigitEntry.append(
      current: _isPrefilled ? '0' : _rawDigits,
      digits: digits,
      maxDigits: _maxDigits,
    );
    if (normalized == null) {
      return;
    }
    _rawDigits = normalized;
    _isPrefilled = false;
    _syncAmountController();
  }

  void _backspace() {
    _isPrefilled = false;
    _rawDigits = _rawDigits.length <= 1 ? '0' : _rawDigits.substring(0, _rawDigits.length - 1);
    _syncAmountController();
  }

  void _syncComposerFromState(CheckoutStagingState state) {
    final remaining = state.remainingToAllocateMinor > 0 ? state.remainingToAllocateMinor : 0;
    if (_lastSyncedRemainingMinor != remaining) {
      _lastSyncedRemainingMinor = remaining;
      _setAmountMinor(remaining);
      _isPrefilled = true;
    }
    if (!_isMethodAvailable(state, _selectedTender.value)) {
      final fallback = _supportedMethods.where((type) => _isMethodAvailable(state, type));
      if (fallback.isNotEmpty) {
        _selectedTender.value = fallback.first;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        widget.totalsSummary,
        const SizedBox(height: Spacing.sm),
        ValueListenableBuilder<TenderType>(
          valueListenable: _selectedTender,
          builder: (context, selectedTender, _) {
            final selectedValue = _supportedMethods.contains(selectedTender)
                ? selectedTender
                : TenderType.cash;
            return PosSelectField<TenderType>(
              key: ValueKey<String>('split-method-select-${selectedValue.name}'),
              labelText: context.strings.payment.paymentMethod,
              value: selectedValue,
              closeSemanticLabel: context.strings.payment.closeMethodList,
              options: <PosSelectOption<TenderType>>[
                for (final method in _supportedMethods)
                  PosSelectOption<TenderType>(
                    value: method,
                    label: context.strings.common.tender(method),
                    subtitle: _isMethodAvailable(state, method)
                        ? null
                        : context.strings.payment.unavailableOfflineShort,
                    enabled: _isMethodAvailable(state, method),
                  ),
              ],
              onChanged: (value) {
                if (_isMethodAvailable(state, value)) {
                  _selectedTender.value = value;
                }
              },
            );
          },
        ),
        if (!state.isOnline) ...<Widget>[
          const SizedBox(height: Spacing.xs),
          Text(
            context.strings.payment.offlineModeCaption,
            key: const ValueKey<String>('split-offline-caption'),
            style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
          ),
        ],
        const SizedBox(height: Spacing.sm),
        PosTextField.currency(
          key: const ValueKey<String>('split-composer-amount'),
          controller: _amountController,
          labelText: context.strings.common.amount,
        ),
        const SizedBox(height: Spacing.sm),
        PosNumericKeypad(
          mode: KeypadMode.currencyGrid,
          spacing: Spacing.sm,
          onDigitPressed: _appendDigits,
          onBackspace: _backspace,
        ),
        const SizedBox(height: Spacing.sm),
        AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[_selectedTender, _enteredAmount]),
          builder: (context, _) {
            final entered = _enteredAmount.value;
            final isTooHigh =
                entered > 0 &&
                CheckoutStagingCalculator(context.storeMoney).resolveLegAmount(
                      state: state,
                      tenderType: _selectedTender.value,
                      requestedMinor: entered,
                    ) ==
                    null;
            final canAdd =
                entered > 0 && !isTooHigh && _isMethodAvailable(state, _selectedTender.value);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (isTooHigh) ...<Widget>[
                  Text(
                    context.strings.payment.amountAboveRemaining,
                    key: const ValueKey<String>('split-amount-too-high'),
                    style: PosTypography.labelMd.copyWith(color: PosColors.error),
                  ),
                  const SizedBox(height: Spacing.sm),
                ],
                PosSecondaryButton(
                  key: const ValueKey<String>('split-add-btn'),
                  label: context.strings.common.add,
                  isEnabled: canAdd,
                  onPressed: canAdd ? () => widget.onAddLeg(_selectedTender.value, entered) : null,
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
