part of 'split_tender_orchestrator_modal.dart';

class _SplitComposerPane extends StatefulWidget {
  const _SplitComposerPane({
    required this.state,
    required this.totalsSummary,
    required this.onAddLeg,
  });

  final CheckoutStagingState state;
  final Widget totalsSummary;
  final void Function(TenderType tenderType, int amountMinor) onAddLeg;

  @override
  State<_SplitComposerPane> createState() => _SplitComposerPaneState();
}

class _SplitComposerPaneState extends State<_SplitComposerPane> {
  static const int _maxDigits = 10;

  static const List<TenderType> _supportedMethods = <TenderType>[
    TenderType.cash,
    TenderType.qris,
    TenderType.edcCard,
    TenderType.loyaltyWallet,
  ];

  final TextEditingController _amountController = TextEditingController();
  final ValueNotifier<TenderType> _selectedTender = ValueNotifier<TenderType>(TenderType.cash);
  final ValueNotifier<int> _enteredAmount = ValueNotifier<int>(0);
  String _rawDigits = '0';
  int? _lastSyncedRemainingMinor;

  @override
  void initState() {
    super.initState();
    _syncComposerFromState(widget.state);
  }

  @override
  void didUpdateWidget(covariant _SplitComposerPane oldWidget) {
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

  String _labelForTender(TenderType type) {
    return switch (type) {
      TenderType.cash => 'Cash',
      TenderType.qris => 'QRIS',
      TenderType.edcCard => 'EDC Card',
      TenderType.loyaltyWallet => 'Loyalty Points',
      TenderType.ewallet => 'E-Wallet',
    };
  }

  bool _isMethodAvailable(CheckoutStagingState state, TenderType type) {
    final railAvailable = state.railAvailability[type]?.isAvailable ?? true;
    return switch (type) {
      TenderType.cash => railAvailable,
      TenderType.edcCard => railAvailable,
      TenderType.qris => state.isOnline && railAvailable,
      TenderType.loyaltyWallet => state.isOnline && railAvailable,
      TenderType.ewallet => state.isOnline && railAvailable,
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
    return IdrFormatter.format(parsed).replaceFirst('Rp ', '');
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
    if (!RegExp(r'^\d+$').hasMatch(digits)) {
      return;
    }
    final base = _rawDigits == '0' ? '' : _rawDigits;
    final normalized = '$base$digits'.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (normalized.length > _maxDigits) {
      return;
    }
    _rawDigits = normalized;
    _syncAmountController();
  }

  void _backspace() {
    _rawDigits = _rawDigits.length <= 1 ? '0' : _rawDigits.substring(0, _rawDigits.length - 1);
    _syncAmountController();
  }

  void _syncComposerFromState(CheckoutStagingState state) {
    final remaining = state.remainingToAllocateMinor > 0 ? state.remainingToAllocateMinor : 0;
    if (_lastSyncedRemainingMinor != remaining) {
      _lastSyncedRemainingMinor = remaining;
      _setAmountMinor(remaining);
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
            return DropdownButtonFormField<TenderType>(
              key: ValueKey<String>('split-method-select-${selectedValue.name}'),
              initialValue: selectedValue,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Payment Method',
                border: OutlineInputBorder(borderRadius: Radii.controlRadius),
                contentPadding: EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.sm),
              ),
              items: <DropdownMenuItem<TenderType>>[
                for (final method in _supportedMethods)
                  DropdownMenuItem<TenderType>(
                    value: method,
                    enabled: _isMethodAvailable(state, method),
                    child: Text(
                      _isMethodAvailable(state, method)
                          ? _labelForTender(method)
                          : '${_labelForTender(method)} (Unavailable)',
                      overflow: TextOverflow.ellipsis,
                      style: PosTypography.bodyMd.copyWith(
                        color: _isMethodAvailable(state, method)
                            ? PosColors.onSurface
                            : PosColors.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
              onChanged: (value) {
                if (value != null && _isMethodAvailable(state, value)) {
                  _selectedTender.value = value;
                }
              },
            );
          },
        ),
        if (!state.isOnline) ...<Widget>[
          const SizedBox(height: Spacing.xs),
          Text(
            'Offline Mode: QRIS and Loyalty Points are unavailable.',
            key: const ValueKey<String>('split-offline-caption'),
            style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
          ),
        ],
        const SizedBox(height: Spacing.sm),
        PosTextField.currency(
          key: const ValueKey<String>('split-composer-amount'),
          controller: _amountController,
          labelText: 'Amount',
        ),
        const SizedBox(height: Spacing.sm),
        NumericKeypad(
          mode: KeypadMode.currencyGrid,
          spacing: Spacing.sm,
          onDigitPressed: _appendDigits,
          onBackspace: _backspace,
        ),
        const SizedBox(height: Spacing.sm),
        ListenableBuilder(
          listenable: Listenable.merge(<Listenable>[_selectedTender, _enteredAmount]),
          builder: (context, _) {
            final canAdd =
                _enteredAmount.value > 0 && _isMethodAvailable(state, _selectedTender.value);
            return SecondaryButton(
              key: const ValueKey<String>('split-add-btn'),
              label: 'Add',
              isEnabled: canAdd,
              onPressed: canAdd
                  ? () => widget.onAddLeg(_selectedTender.value, _enteredAmount.value)
                  : null,
            );
          },
        ),
      ],
    );
  }
}
