import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_modal_sheet.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_filter_chip.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:aegistill_mpos/domain/financial/idr_formatter.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/bloc/checkout_staging_bloc.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/bloc/checkout_staging_event.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/bloc/checkout_staging_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Canonical Screen 02B Split-Tender Orchestrator Modal with 02D EDC Offline Guard (`#56`).
class SplitTenderOrchestratorModal extends StatelessWidget {
  const SplitTenderOrchestratorModal({super.key, this.onClose, this.onLocked});

  final VoidCallback? onClose;
  final VoidCallback? onLocked;

  String _labelForTender(TenderType type) {
    return switch (type) {
      TenderType.cash => 'Cash',
      TenderType.qris => 'QRIS',
      TenderType.edcCard => 'EDC Card',
      TenderType.loyaltyWallet => 'Loyalty Points',
      TenderType.ewallet => 'E-Wallet',
    };
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CheckoutStagingBloc, CheckoutStagingState>(
      listenWhen: (prev, curr) => prev.lockedOrderId == null && curr.lockedOrderId != null,
      listener: (context, state) => onLocked?.call(),
      builder: (context, state) {
        final bloc = context.read<CheckoutStagingBloc>();
        final hasUnavailableEdcLeg = state.legs.any(
          (leg) =>
              leg.tenderType == TenderType.edcCard &&
              !(state.railAvailability[TenderType.edcCard]?.isAvailable ?? true),
        );
        final canLockSplit = state.legs.length >= 2 && state.canLock;

        return AegisModalSheet(
          maxWidth: 520,
          title: 'Split Payment',
          onClose: onClose,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                AegisInsetContainer(
                  hasBorder: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        'REMAINING TO ALLOCATE',
                        style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
                      ),
                      const SizedBox(height: AegisSpacing.xs),
                      AegisCurrencyText(
                        key: const ValueKey<String>('split-remaining-amount'),
                        amountMinor: state.remainingToAllocateMinor,
                        style: AegisTypography.displayLg.copyWith(color: AegisColors.onSurface),
                      ),
                      const SizedBox(height: AegisSpacing.xs),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              'Order Total',
                              style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurface),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: AegisSpacing.xs),
                          AegisCurrencyText(
                            amountMinor: state.orderTotalMinor,
                            style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
                          ),
                        ],
                      ),
                      if (state.cashRoundingMinor != 0) ...<Widget>[
                        const SizedBox(height: AegisSpacing.xs),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                'Cash Rounding (50 IDR)',
                                style: AegisTypography.labelMd.copyWith(
                                  color: AegisColors.onSurface,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: AegisSpacing.xs),
                            AegisCurrencyText(
                              amountMinor: state.cashRoundingMinor,
                              showPlusSign: true,
                              style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (hasUnavailableEdcLeg) ...<Widget>[
                  const SizedBox(height: AegisSpacing.sm),
                  const AegisCalloutBanner(
                    key: ValueKey<String>('split-edc-offline-guard'),
                    tone: AegisCalloutTone.warning,
                    title: 'EDC Terminal Disconnected',
                    message: 'Remove the unavailable EDC leg or reconnect PAX A920 before locking.',
                    isLiveRegion: true,
                  ),
                ],
                const SizedBox(height: AegisSpacing.md),
                Text(
                  'ADD REMAINING TENDER',
                  style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
                ),
                const SizedBox(height: AegisSpacing.xs),
                Wrap(
                  spacing: AegisSpacing.xs,
                  runSpacing: AegisSpacing.xs,
                  children: <Widget>[
                    _TenderChip(
                      key: const ValueKey<String>('add-tender-cash'),
                      label: '+ Cash',
                      enabled: state.railAvailability[TenderType.cash]?.isAvailable ?? true,
                      onTap: () => bloc.add(const TenderLegAdded(TenderType.cash)),
                    ),
                    _TenderChip(
                      key: const ValueKey<String>('add-tender-qris'),
                      label: '+ QRIS',
                      enabled:
                          state.isOnline &&
                          (state.railAvailability[TenderType.qris]?.isAvailable ?? true),
                      onTap: () => bloc.add(const TenderLegAdded(TenderType.qris)),
                    ),
                    _TenderChip(
                      key: const ValueKey<String>('add-tender-edc'),
                      label: '+ EDC Card',
                      enabled: state.railAvailability[TenderType.edcCard]?.isAvailable ?? true,
                      onTap: () => bloc.add(const TenderLegAdded(TenderType.edcCard)),
                    ),
                    _TenderChip(
                      key: const ValueKey<String>('add-tender-loyalty'),
                      label: '+ Loyalty Points',
                      enabled:
                          state.isOnline &&
                          (state.railAvailability[TenderType.loyaltyWallet]?.isAvailable ?? true),
                      onTap: () => bloc.add(const TenderLegAdded(TenderType.loyaltyWallet)),
                    ),
                    AegisSecondaryButton(
                      key: const ValueKey<String>('split-evenly-btn'),
                      label: 'Split Evenly',
                      onPressed: state.legs.length >= 2
                          ? () => bloc.add(const SplitEvenlyRequested())
                          : null,
                    ),
                  ],
                ),
                if (!state.isOnline) ...<Widget>[
                  const SizedBox(height: AegisSpacing.xs),
                  Text(
                    'Offline Mode: QRIS and Loyalty Points are unavailable.',
                    key: const ValueKey<String>('split-offline-caption'),
                    style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
                  ),
                ],
                const SizedBox(height: AegisSpacing.md),
                for (var index = 0; index < state.legs.length; index++) ...<Widget>[
                  if (index > 0) const SizedBox(height: AegisSpacing.sm),
                  _SplitLegCard(
                    leg: state.legs[index],
                    title: 'Leg ${index + 1}: ${_labelForTender(state.legs[index].tenderType)}',
                    isUnavailable:
                        !(state.railAvailability[state.legs[index].tenderType]?.isAvailable ??
                            true),
                    onAmountChanged: (amount) => bloc.add(
                      TenderLegAmountChanged(legId: state.legs[index].id, amountMinor: amount),
                    ),
                    onRemove: () => bloc.add(TenderLegRemoved(state.legs[index].id)),
                  ),
                ],
                const SizedBox(height: AegisSpacing.md),
                AegisPrimaryButton(
                  key: const ValueKey<String>('split-lock-and-pay-btn'),
                  label: 'Lock & Pay ${IdrFormatter.format(state.orderTotalMinor)}',
                  isEnabled: canLockSplit,
                  enableTapGuard: false,
                  onPressed: canLockSplit
                      ? () => bloc.add(const ConfirmAndLockOrderRequested())
                      : null,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TenderChip extends StatelessWidget {
  const _TenderChip({required this.label, required this.enabled, required this.onTap, super.key});

  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AegisFilterChip(
      label: label,
      selected: false,
      onSelected: enabled ? (_) => onTap() : null,
    );
  }
}

class _SplitLegCard extends StatefulWidget {
  const _SplitLegCard({
    required this.leg,
    required this.title,
    required this.isUnavailable,
    required this.onAmountChanged,
    required this.onRemove,
    super.key,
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
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '${widget.leg.amountMinor}');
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
