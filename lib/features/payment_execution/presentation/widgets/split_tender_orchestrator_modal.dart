import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/modal_sheet.dart';
import 'package:pos/core/ui/primitives/callout_banner.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/filter_chip.dart';
import 'package:pos/core/ui/primitives/inset_container.dart';
import 'package:pos/core/ui/primitives/numeric_keypad.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/financial/idr_formatter.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_bloc.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_event.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_state.dart';

part 'split_leg_card.dart';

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
        final isTablet = MediaQuery.sizeOf(context).width >= Spacing.tabletBreakpoint;

        final totalsSummary = InsetContainer(
          hasBorder: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Remaining',
                style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
              ),
              const SizedBox(height: Spacing.xs),
              CurrencyText(
                key: const ValueKey<String>('split-remaining-amount'),
                amountMinor: state.remainingToAllocateMinor,
                style: PosTypography.displayLg.copyWith(color: PosColors.onSurface),
              ),
              const SizedBox(height: Spacing.xs),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Order Total',
                      style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: Spacing.xs),
                  CurrencyText(
                    amountMinor: state.orderTotalMinor,
                    style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                  ),
                ],
              ),
              if (state.cashRoundingMinor != 0) ...<Widget>[
                const SizedBox(height: Spacing.xs),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Cash Rounding (50 IDR)',
                        style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: Spacing.xs),
                    CurrencyText(
                      amountMinor: state.cashRoundingMinor,
                      showPlusSign: true,
                      style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );

        final edcOfflineBanner = hasUnavailableEdcLeg
            ? const CalloutBanner(
                key: ValueKey<String>('split-edc-offline-guard'),
                tone: CalloutTone.warning,
                title: 'EDC Terminal Disconnected',
                message: 'Remove the EDC card payment or reconnect the terminal to continue.',
                isLiveRegion: true,
              )
            : null;

        final methodChips = <Widget>[
          Text(
            'Add Payment Method',
            style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
          ),
          const SizedBox(height: Spacing.xs),
          Wrap(
            spacing: Spacing.xs,
            runSpacing: Spacing.xs,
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
              SecondaryButton(
                key: const ValueKey<String>('split-evenly-btn'),
                label: 'Split Evenly',
                onPressed: state.legs.length >= 2
                    ? () => bloc.add(const SplitEvenlyRequested())
                    : null,
              ),
            ],
          ),
          if (!state.isOnline) ...<Widget>[
            const SizedBox(height: Spacing.xs),
            Text(
              'Offline Mode: QRIS and Loyalty Points are unavailable.',
              key: const ValueKey<String>('split-offline-caption'),
              style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
            ),
          ],
        ];

        final legListAndAction = <Widget>[
          if (state.legs.isNotEmpty) const SizedBox(height: Spacing.md),
          for (var index = 0; index < state.legs.length; index++) ...<Widget>[
            if (index > 0) const SizedBox(height: Spacing.sm),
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
          const SizedBox(height: Spacing.md),
          PrimaryButton(
            key: const ValueKey<String>('split-lock-and-pay-btn'),
            label: 'Pay ${IdrFormatter.format(state.orderTotalMinor)}',
            isEnabled: canLockSplit,
            enableTapGuard: false,
            onPressed: canLockSplit ? () => bloc.add(const ConfirmAndLockOrderRequested()) : null,
          ),
        ];

        return ModalSheet(
          maxWidth: 820,
          title: 'Split Payment',
          onClose: onClose,
          child: isTablet
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          ...methodChips,
                          if (edcOfflineBanner != null) ...<Widget>[
                            const SizedBox(height: Spacing.sm),
                            edcOfflineBanner,
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: Spacing.xl),
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[totalsSummary, ...legListAndAction],
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    totalsSummary,
                    if (edcOfflineBanner != null) ...<Widget>[
                      const SizedBox(height: Spacing.sm),
                      edcOfflineBanner,
                    ],
                    const SizedBox(height: Spacing.md),
                    ...methodChips,
                    ...legListAndAction,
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
    return PosFilterChip(
      label: label,
      selected: false,
      onSelected: enabled ? (_) => onTap() : null,
    );
  }
}
