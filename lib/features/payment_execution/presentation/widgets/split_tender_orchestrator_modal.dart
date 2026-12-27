import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_modal_sheet.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_filter_chip.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_numeric_keypad.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:aegistill_mpos/domain/financial/idr_formatter.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/bloc/checkout_staging_bloc.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/bloc/checkout_staging_event.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/bloc/checkout_staging_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'split_leg_card.dart';

/// Canonical Screen 02B Split-Tender Orchestrator Modal with 02D EDC Offline Guard (`#56`).
class SplitTenderOrchestratorModal extends StatelessWidget {
  const SplitTenderOrchestratorModal({super.key, this.onClose, this.onLocked, this.onLockedOrder});

  final VoidCallback? onClose;
  final VoidCallback? onLocked;
  final ValueChanged<String>? onLockedOrder;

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
      listener: (context, state) {
        final orderId = state.lockedOrderId;
        if (orderId != null) {
          onLockedOrder?.call(orderId);
        }
        onLocked?.call();
      },
      builder: (context, state) {
        final bloc = context.read<CheckoutStagingBloc>();
        final hasUnavailableEdcLeg = state.legs.any(
          (leg) =>
              leg.tenderType == TenderType.edcCard &&
              !(state.railAvailability[TenderType.edcCard]?.isAvailable ?? true),
        );
        final canLockSplit = state.legs.length >= 2 && state.canLock;
        final isTablet = MediaQuery.sizeOf(context).width >= AegisSpacing.tabletBreakpoint;

        final totalsSummary = AegisInsetContainer(
          hasBorder: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Remaining',
                style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurfaceVariant),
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
                        style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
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
        );

        final edcOfflineBanner = hasUnavailableEdcLeg
            ? const AegisCalloutBanner(
                key: ValueKey<String>('split-edc-offline-guard'),
                tone: AegisCalloutTone.warning,
                title: 'EDC Terminal Disconnected',
                message: 'Remove the EDC card payment or reconnect the terminal to continue.',
                isLiveRegion: true,
              )
            : null;

        final methodSelector = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              'Add Payment Method',
              style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurfaceVariant),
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
            if (edcOfflineBanner != null) ...<Widget>[
              const SizedBox(height: AegisSpacing.sm),
              edcOfflineBanner,
            ],
          ],
        );

        final splitsAndTotals = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            totalsSummary,
            if (state.legs.isNotEmpty) const SizedBox(height: AegisSpacing.md),
            for (var index = 0; index < state.legs.length; index++) ...<Widget>[
              if (index > 0) const SizedBox(height: AegisSpacing.sm),
              _SplitLegCard(
                leg: state.legs[index],
                title: 'Payment ${index + 1} · ${_labelForTender(state.legs[index].tenderType)}',
                isUnavailable:
                    !(state.railAvailability[state.legs[index].tenderType]?.isAvailable ?? true),
                onAmountChanged: (amount) => bloc.add(
                  TenderLegAmountChanged(legId: state.legs[index].id, amountMinor: amount),
                ),
                onRemove: () => bloc.add(TenderLegRemoved(state.legs[index].id)),
              ),
            ],
            const SizedBox(height: AegisSpacing.md),
            AegisPrimaryButton(
              key: const ValueKey<String>('split-lock-and-pay-btn'),
              label: 'Pay ${IdrFormatter.format(state.orderTotalMinor)}',
              isEnabled: canLockSplit,
              enableTapGuard: false,
              onPressed: canLockSplit
                  ? () => bloc.add(const ConfirmAndLockOrderRequested())
                  : null,
            ),
          ],
        );

        return AegisModalSheet(
          maxWidth: 820,
          title: 'Split Payment',
          onClose: onClose,
          child: isTablet
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(flex: 5, child: methodSelector),
                    const SizedBox(width: AegisSpacing.xl),
                    Expanded(flex: 6, child: splitsAndTotals),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    totalsSummary,
                    if (edcOfflineBanner != null) ...<Widget>[
                      const SizedBox(height: AegisSpacing.sm),
                      edcOfflineBanner,
                    ],
                    const SizedBox(height: AegisSpacing.md),
                    Text(
                      'Add Payment Method',
                      style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurfaceVariant),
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
                              (state.railAvailability[TenderType.loyaltyWallet]?.isAvailable ??
                                  true),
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
                    if (state.legs.isNotEmpty) const SizedBox(height: AegisSpacing.md),
                    for (var index = 0; index < state.legs.length; index++) ...<Widget>[
                      if (index > 0) const SizedBox(height: AegisSpacing.sm),
                      _SplitLegCard(
                        leg: state.legs[index],
                        title:
                            'Payment ${index + 1} · ${_labelForTender(state.legs[index].tenderType)}',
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
                      label: 'Pay ${IdrFormatter.format(state.orderTotalMinor)}',
                      isEnabled: canLockSplit,
                      enableTapGuard: false,
                      onPressed: canLockSplit
                          ? () => bloc.add(const ConfirmAndLockOrderRequested())
                          : null,
                    ),
                  ],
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
