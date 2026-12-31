import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/capabilities/context/payment_rail_context.dart';
import 'package:pos/core/capabilities/contracts/payment_rail_capability.dart';
import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_icon_badge.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_pressable.dart';
import 'package:pos/core/ui/primitives/pos_text_button.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/features/payment_execution/application/payment_method_policy.dart';

class ChoosePaymentMethodModal extends StatefulWidget {
  const ChoosePaymentMethodModal({
    required this.orderNumber,
    required this.totalDueMinor,
    required this.cashRoundingDeltaMinor,
    required this.dualClock,
    required this.onTenderSelected,
    required this.onOpenSplitPayment,
    super.key,
    this.isOnline = true,
    this.isEdcConnected = true,
    this.isOfflineCapReached = false,
    this.policy = PaymentMethodPolicy.cashierAdmin,
    this.paymentRails,
    this.accessMode = AccessMode.cashierAdmin,
  });

  static const int singleFlightWindowMs = 750;

  final String orderNumber;
  final int totalDueMinor;
  final int cashRoundingDeltaMinor;
  final DualClock dualClock;
  final bool isOnline;
  final bool isEdcConnected;
  final bool isOfflineCapReached;
  final PaymentMethodPolicy policy;
  final List<PaymentRailCapability>? paymentRails;
  final AccessMode accessMode;
  final ValueChanged<TenderType> onTenderSelected;
  final VoidCallback onOpenSplitPayment;

  static Future<void> show({
    required BuildContext context,
    required String orderNumber,
    required int totalDueMinor,
    required int cashRoundingDeltaMinor,
    required DualClock dualClock,
    required ValueChanged<TenderType> onTenderSelected,
    required VoidCallback onOpenSplitPayment,
    bool isOnline = true,
    bool isEdcConnected = true,
    bool isOfflineCapReached = false,
    PaymentMethodPolicy policy = PaymentMethodPolicy.cashierAdmin,
    List<PaymentRailCapability>? paymentRails,
    AccessMode accessMode = AccessMode.cashierAdmin,
  }) {
    return PosModalSheet.present<void>(
      context: context,
      builder: (_) => ChoosePaymentMethodModal(
        orderNumber: orderNumber,
        totalDueMinor: totalDueMinor,
        cashRoundingDeltaMinor: cashRoundingDeltaMinor,
        dualClock: dualClock,
        isOnline: isOnline,
        isEdcConnected: isEdcConnected,
        isOfflineCapReached: isOfflineCapReached,
        policy: policy,
        paymentRails: paymentRails,
        accessMode: accessMode,
        onTenderSelected: onTenderSelected,
        onOpenSplitPayment: onOpenSplitPayment,
      ),
    );
  }

  @override
  State<ChoosePaymentMethodModal> createState() => _ChoosePaymentMethodModalState();
}

class _ChoosePaymentMethodModalState extends State<ChoosePaymentMethodModal> {
  int _lastTapMonotonicMs = -10000;

  bool _acquireSingleFlight() {
    final nowMs = widget.dualClock.monotonicMs;
    if (nowMs - _lastTapMonotonicMs < ChoosePaymentMethodModal.singleFlightWindowMs) {
      return false;
    }
    _lastTapMonotonicMs = nowMs;
    return true;
  }

  void _handleSelect(TenderType tender) {
    if (!_acquireSingleFlight()) {
      return;
    }
    widget.onTenderSelected(tender);
  }

  @override
  Widget build(BuildContext context) {
    final edcEnabled = widget.isEdcConnected && (widget.isOnline || !widget.isOfflineCapReached);
    final edcSubtitle = !widget.isEdcConnected
        ? context.strings.payment.edcDisconnected
        : (!widget.isOnline && widget.isOfflineCapReached
              ? context.strings.payment.offlineCapReached
              : null);

    final qrisEnabled = widget.isOnline;
    final qrisSubtitle = widget.isOnline ? null : context.strings.payment.unavailableOffline;
    final policy = widget.policy;
    final strings = context.strings.payment;

    return PosModalSheet(
      maxWidth: 480,
      title: policy.modalTitle(strings),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          PosInsetContainer(
            hasBorder: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  policy.captionForOrder(strings, widget.orderNumber),
                  style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
                ),
                const SizedBox(height: Spacing.xs),
                PosCurrencyText(
                  key: const ValueKey<String>('payment-method-total-due'),
                  amountMinor: widget.totalDueMinor,
                  style: PosTypography.displayLg,
                ),
              ],
            ),
          ),
          const SizedBox(height: Spacing.md),
          if (widget.paymentRails case final rails?)
            ..._buildConfiguredRails(context, rails)
          else ...<Widget>[
            _TenderOptionCard(
              key: const ValueKey<String>('tender-option-edc'),
              icon: LucideIcons.creditCard,
              title: policy.edcCardTitle(strings),
              subtitle: edcSubtitle,
              enabled: edcEnabled,
              onTap: () => _handleSelect(TenderType.edcCard),
            ),
            const SizedBox(height: Spacing.sm),
            _TenderOptionCard(
              key: const ValueKey<String>('tender-option-qris'),
              icon: LucideIcons.qrCode,
              title: policy.qrisTitle(strings),
              subtitle: qrisSubtitle,
              enabled: qrisEnabled,
              onTap: () => _handleSelect(TenderType.qris),
            ),
            const SizedBox(height: Spacing.sm),
            _TenderOptionCard(
              key: const ValueKey<String>('tender-option-va'),
              icon: LucideIcons.landmark,
              title: context.strings.common.virtualAccount,
              subtitle: qrisSubtitle,
              enabled: qrisEnabled,
              onTap: () => _handleSelect(TenderType.virtualAccount),
            ),
            if (policy.allowCash) ...<Widget>[
              const SizedBox(height: Spacing.sm),
              _TenderOptionCard(
                key: const ValueKey<String>('tender-option-cash'),
                icon: LucideIcons.banknote,
                title: context.strings.common.cash,
                enabled: true,
                onTap: () => _handleSelect(TenderType.cash),
              ),
            ],
          ],
          if (policy.allowSplitPayment) ...<Widget>[
            const SizedBox(height: Spacing.md),
            PosTextButton(
              key: const ValueKey<String>('payment-method-split-btn'),
              onPressed: () {
                if (_acquireSingleFlight()) {
                  widget.onOpenSplitPayment();
                }
              },
              label: context.posCopy.splitPaymentLabel,
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildConfiguredRails(BuildContext context, List<PaymentRailCapability> rails) {
    final railContext = PaymentRailContext(
      accessMode: widget.accessMode,
      copy: context.posCopy,
      commonStrings: context.strings.common,
      paymentStrings: context.strings.payment,
      isOnline: widget.isOnline,
      isEdcConnected: widget.isEdcConnected,
      isOfflineCapReached: widget.isOfflineCapReached,
    );
    final widgets = <Widget>[];
    for (final rail in rails) {
      final availability = rail.evaluateAvailability(railContext);
      if (!availability.visible) {
        continue;
      }
      if (widgets.isNotEmpty) {
        widgets.add(const SizedBox(height: Spacing.sm));
      }
      widgets.add(
        _TenderOptionCard(
          key: ValueKey<String>('tender-option-${rail.id}'),
          icon: rail.icon,
          title: rail.title(railContext),
          subtitle: availability.subtitle,
          enabled: availability.enabled,
          onTap: () => _handleSelect(rail.tenderType),
        ),
      );
    }
    return widgets;
  }
}

class _TenderOptionCard extends StatelessWidget {
  const _TenderOptionCard({
    required this.icon,
    required this.title,
    required this.enabled,
    required this.onTap,
    this.subtitle,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeSubtitle = subtitle;
    return Semantics(
      button: true,
      enabled: enabled,
      label: activeSubtitle == null ? title : '$title, $activeSubtitle',
      child: Material(
        color: enabled ? PosColors.surfaceContainer : PosColors.surfaceSubtle,
        shape: const RoundedRectangleBorder(
          borderRadius: Radii.controlRadius,
          side: BorderSide(color: PosColors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: PosPressable(
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 68),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.sm),
              child: Row(
                children: <Widget>[
                  PosIconBadge(
                    icon: icon,
                    tone: enabled ? IconBadgeTone.primarySoft : IconBadgeTone.neutralSubtle,
                  ),
                  const SizedBox(width: Spacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          title,
                          style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                        ),
                        if (activeSubtitle != null) ...<Widget>[
                          const SizedBox(height: Spacing.xs),
                          Text(
                            activeSubtitle,
                            style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Icon(
                    enabled ? LucideIcons.chevronRight : LucideIcons.lock,
                    color: PosColors.onSurface,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
