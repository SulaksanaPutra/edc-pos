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

  @override
  void initState() {
    super.initState();
    _controller.text = '${widget.leg.amountMinor}';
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
            keyboardType: TextInputType.number,
            scrollPadding: const EdgeInsets.only(bottom: 96),
            inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Leg Amount (IDR)'),
            onChanged: (value) {
              final parsed = int.tryParse(value) ?? 0;
              widget.onAmountChanged(parsed);
            },
          ),
        ],
      ),
    );
  }
}
