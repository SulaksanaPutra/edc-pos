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
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _controller.text = '${widget.leg.amountMinor}';
    _focusNode.addListener(_onFocusChanged);
  }

  void _onFocusChanged() {
    if (!mounted) {
      return;
    }
    setState(() => _isFocused = _focusNode.hasFocus);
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
    widget.onAmountChanged(int.tryParse(next) ?? 0);
  }

  void _backspace() {
    final current = _controller.text;
    final next = current.length <= 1 ? '0' : current.substring(0, current.length - 1);
    _controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    widget.onAmountChanged(int.tryParse(next) ?? 0);
  }

  @override
  void didUpdateWidget(covariant _SplitLegCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final currentParsed = int.tryParse(_controller.text) ?? 0;
    if (currentParsed != widget.leg.amountMinor) {
      final nextText = '${widget.leg.amountMinor}';
      _controller.value = TextEditingValue(
        text: nextText,
        selection: TextSelection.collapsed(offset: nextText.length),
      );
    }
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocusChanged)
      ..dispose();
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
            keyboardType: TextInputType.none,
            scrollPadding: const EdgeInsets.only(bottom: 96),
            inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Leg Amount (IDR)'),
            onChanged: (value) {
              final parsed = int.tryParse(value) ?? 0;
              widget.onAmountChanged(parsed);
            },
          ),
          if (_isFocused) ...<Widget>[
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
        ],
      ),
    );
  }
}
