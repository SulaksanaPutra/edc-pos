part of 'split_tender_orchestrator_modal.dart';

class _SplitLegCard extends StatefulWidget {
  const _SplitLegCard({
    required this.leg,
    required this.title,
    required this.isUnavailable,
    required this.onAmountChanged,
    required this.onRemove,
  });

  final StagedTenderLeg leg;
  final String title;
  final bool isUnavailable;
  final ValueChanged<int> onAmountChanged;
  final VoidCallback onRemove;

  @override
  State<_SplitLegCard> createState() => _SplitLegCardState();
}

class _SplitLegCardState extends State<_SplitLegCard> {
  static const int _maxDigits = 10;

  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String _rawDigits = '0';

  @override
  void initState() {
    super.initState();
    _rawDigits = widget.leg.amountMinor >= 0 ? widget.leg.amountMinor.toString() : '0';
    _syncController();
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
    widget.onAmountChanged(int.tryParse(_rawDigits) ?? 0);
  }

  void _backspace() {
    _rawDigits = _rawDigits.length <= 1 ? '0' : _rawDigits.substring(0, _rawDigits.length - 1);
    _syncController();
    widget.onAmountChanged(int.tryParse(_rawDigits) ?? 0);
  }

  @override
  void didUpdateWidget(covariant _SplitLegCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final currentParsed = int.tryParse(_rawDigits) ?? 0;
    if (currentParsed != widget.leg.amountMinor) {
      _rawDigits = widget.leg.amountMinor >= 0 ? widget.leg.amountMinor.toString() : '0';
      _syncController();
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AegisInsetContainer(
      hasBorder: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  widget.isUnavailable ? '${widget.title} · Unavailable' : widget.title,
                  style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
                ),
              ),
              IconButton(
                key: ValueKey<String>('remove-leg-${widget.leg.id}'),
                tooltip: 'Remove ${widget.title}',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: widget.onRemove,
                icon: const Icon(Icons.delete_outline_rounded, color: AegisColors.onSurface),
              ),
            ],
          ),
          const SizedBox(height: AegisSpacing.xs),
          TextFormField(
            key: ValueKey<String>('leg-amount-${widget.leg.id}'),
            controller: _controller,
            focusNode: _focusNode,
            readOnly: true,
            keyboardType: TextInputType.none,
            enableInteractiveSelection: false,
            showCursor: false,
            scrollPadding: const EdgeInsets.only(bottom: 96),
            decoration: const InputDecoration(labelText: 'Amount', prefixText: 'Rp '),
          ),
          ListenableBuilder(
            listenable: _focusNode,
            builder: (context, _) {
              if (!_focusNode.hasFocus) {
                return const SizedBox.shrink();
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const SizedBox(height: AegisSpacing.sm),
                  AegisNumericKeypad(
                    mode: AegisKeypadMode.currencyGrid,
                    spacing: AegisSpacing.xs,
                    onDigitPressed: _appendDigits,
                    onBackspace: _backspace,
                  ),
                  const SizedBox(height: AegisSpacing.xs),
                  Align(
                    alignment: Alignment.centerRight,
                    child: AegisSecondaryButton(label: 'Done', onPressed: _focusNode.unfocus),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
