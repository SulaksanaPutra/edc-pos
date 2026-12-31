import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/copy/payment_method_labels.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/pos_responsive_scaffold.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_smooth_step_switcher.dart';
import 'package:pos/core/ui/store_money_scope.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_bloc.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_event.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_state.dart';
import 'package:pos/features/payment_execution/presentation/widgets/split_composer_pane.dart';
import 'package:pos/features/payment_execution/presentation/widgets/split_leg_card.dart';

class SplitTenderOrchestratorModal extends StatelessWidget {
  const SplitTenderOrchestratorModal({super.key, this.onClose, this.onLocked, this.onLockedOrder});

  final VoidCallback? onClose;
  final VoidCallback? onLocked;
  final ValueChanged<String>? onLockedOrder;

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
        final isTablet = PosResponsiveScaffold.isTabletWidth(MediaQuery.sizeOf(context).width);

        final totalsSummary = PosInsetContainer(
          hasBorder: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                context.strings.payment.remaining,
                style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
              ),
              SizedBox(height: Spacing.xs),
              PosCurrencyText(
                key: const ValueKey<String>('split-remaining-amount'),
                amountMinor: state.remainingToAllocateMinor,
                style: PosTypography.displayLg.copyWith(color: PosColors.onSurface),
              ),
              SizedBox(height: Spacing.xs),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      context.strings.payment.orderTotal,
                      style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(width: Spacing.xs),
                  PosCurrencyText(
                    amountMinor: state.orderTotalMinor,
                    style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                  ),
                ],
              ),
              if (state.cashRoundingMinor != 0) ...<Widget>[
                SizedBox(height: Spacing.xs),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        context.strings.payment.cashRounding,
                        style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: Spacing.xs),
                    PosCurrencyText(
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
            ? PosCalloutBanner(
                key: const ValueKey<String>('split-edc-offline-guard'),
                tone: CalloutTone.warning,
                title: context.strings.payment.edcTerminalDisconnected,
                message: context.strings.payment.edcTerminalDisconnectedMessage,
                isLiveRegion: true,
              )
            : null;

        final composerSection = SplitComposerPane(
          state: state,
          totalsSummary: totalsSummary,
          onAddLeg: (tenderType, amountMinor) =>
              bloc.add(CheckoutStagingTenderLegAdded(tenderType, amountMinor: amountMinor)),
        );

        final paymentListSection = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Align(
              alignment: Alignment.centerLeft,
              child: Text(context.strings.payment.addedPayments, style: PosTypography.labelMd),
            ),
            SizedBox(height: Spacing.xs),
            if (state.legs.isEmpty)
              PosInsetContainer(
                hasBorder: true,
                child: Text(
                  context.strings.payment.noPayments,
                  style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
                ),
              )
            else ...<Widget>[
              for (var index = 0; index < state.legs.length; index++) ...<Widget>[
                if (index > 0) SizedBox(height: Spacing.xs),
                SplitLegCard(
                  leg: state.legs[index],
                  title: context.strings.payment.paymentNumber(
                    index + 1,
                    context.strings.common.tender(state.legs[index].tenderType),
                  ),
                  isUnavailable:
                      !(state.railAvailability[state.legs[index].tenderType]?.isAvailable ?? true),
                  onRemove: () => bloc.add(CheckoutStagingTenderLegRemoved(state.legs[index].id)),
                ),
              ],
              if (edcOfflineBanner != null) ...<Widget>[
                SizedBox(height: Spacing.sm),
                edcOfflineBanner,
              ],
              if (state.hasSaveFailed) ...<Widget>[
                SizedBox(height: Spacing.sm),
                PosCalloutBanner(
                  key: const ValueKey<String>('split-save-failed-banner'),
                  tone: CalloutTone.warning,
                  title: context.strings.payment.splitNotCompleted,
                  message: context.strings.notices.text(const Notice(NoticeCode.paymentSaveFailed)),
                  isLiveRegion: true,
                ),
              ],
              if (state.legs.length >= 2) ...<Widget>[
                SizedBox(height: Spacing.sm),
                PosSecondaryButton(
                  key: const ValueKey<String>('split-evenly-btn'),
                  label: context.strings.payment.splitEvenly,
                  onPressed: () => bloc.add(const CheckoutStagingSplitEvenlyRequested()),
                ),
              ],
              SizedBox(height: Spacing.md),
              PosPrimaryButton(
                key: const ValueKey<String>('split-lock-and-pay-btn'),
                label: context.strings.payment.payAmount(
                  context.formatMoney(state.orderTotalMinor),
                ),
                isEnabled: canLockSplit,
                enableTapGuard: false,
                onPressed: canLockSplit
                    ? () => bloc.add(const CheckoutStagingConfirmAndLockOrderRequested())
                    : null,
              ),
            ],
          ],
        );

        return PosModalSheet(
          maxWidth: 820,
          title: context.strings.payment.splitPayment,
          onClose: onClose,
          child: PosSmoothStepSwitcher(
            slide: false,
            child: isTablet
                ? Row(
                    key: const ValueKey<String>('split-layout-tablet'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(flex: 5, child: paymentListSection),
                      SizedBox(width: Spacing.xl),
                      Expanded(flex: 6, child: composerSection),
                    ],
                  )
                : Column(
                    key: const ValueKey<String>('split-layout-mobile'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      composerSection,
                      SizedBox(height: Spacing.md),
                      paymentListSection,
                    ],
                  ),
          ),
        );
      },
    );
  }
}
