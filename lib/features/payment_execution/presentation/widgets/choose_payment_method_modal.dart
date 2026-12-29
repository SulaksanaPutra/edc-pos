import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/ui/overlays/modal_sheet.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/icon_badge.dart';
import 'package:pos/core/ui/primitives/inset_container.dart';
import 'package:pos/domain/enums/tender_type.dart';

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
    this.isGuestSelfCheckout = false,
  });

  static const int singleFlightWindowMs = 750;

  final String orderNumber;
  final int totalDueMinor;
  final int cashRoundingDeltaMinor;
  final DualClock dualClock;
  final bool isOnline;
  final bool isEdcConnected;
  final bool isOfflineCapReached;
  final bool isGuestSelfCheckout;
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
    bool isGuestSelfCheckout = false,
  }) {
    return ModalSheet.present<void>(
      context: context,
      builder: (_) => ChoosePaymentMethodModal(
        orderNumber: orderNumber,
        totalDueMinor: totalDueMinor,
        cashRoundingDeltaMinor: cashRoundingDeltaMinor,
        dualClock: dualClock,
        isOnline: isOnline,
        isEdcConnected: isEdcConnected,
        isOfflineCapReached: isOfflineCapReached,
        isGuestSelfCheckout: isGuestSelfCheckout,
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
        ? 'PAX A920 Disconnected'
        : (!widget.isOnline && widget.isOfflineCapReached
              ? 'Offline Mode · Offline Cap Reached'
              : null);

    final qrisEnabled = widget.isOnline;
    final qrisSubtitle = widget.isOnline ? null : 'Unavailable while offline';

    final cashEnabled = !widget.isGuestSelfCheckout;
    final cashSubtitle = widget.isGuestSelfCheckout
        ? 'Cashless rails only in Self-Checkout mode'
        : null;

    final isCustomer = widget.isGuestSelfCheckout;

    return ModalSheet(
      maxWidth: 480,
      title: isCustomer ? 'Select Payment Method' : 'Choose Payment Method',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          InsetContainer(
            hasBorder: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  isCustomer ? 'TOTAL TO PAY' : 'ORDER ${widget.orderNumber}',
                  style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
                ),
                const SizedBox(height: Spacing.xs),
                CurrencyText(
                  key: const ValueKey<String>('payment-method-total-due'),
                  amountMinor: widget.totalDueMinor,
                  style: PosTypography.displayLg,
                ),
              ],
            ),
          ),
          const SizedBox(height: Spacing.md),
          _TenderOptionCard(
            key: const ValueKey<String>('tender-option-edc'),
            icon: LucideIcons.creditCard,
            title: isCustomer ? 'Card (Tap or Insert)' : 'EDC Card (Chip or Tap)',
            subtitle: edcSubtitle,
            enabled: edcEnabled,
            onTap: () => _handleSelect(TenderType.edcCard),
          ),
          const SizedBox(height: Spacing.sm),
          _TenderOptionCard(
            key: const ValueKey<String>('tender-option-qris'),
            icon: LucideIcons.qrCode,
            title: isCustomer ? 'QRIS' : 'Dynamic QRIS',
            subtitle: qrisSubtitle,
            enabled: qrisEnabled,
            onTap: () => _handleSelect(TenderType.qris),
          ),
          const SizedBox(height: Spacing.sm),
          _TenderOptionCard(
            key: const ValueKey<String>('tender-option-va'),
            icon: LucideIcons.landmark,
            title: 'Virtual Account',
            subtitle: qrisSubtitle,
            enabled: qrisEnabled,
            onTap: () => _handleSelect(TenderType.virtualAccount),
          ),
          if (!isCustomer) ...<Widget>[
            const SizedBox(height: Spacing.sm),
            _TenderOptionCard(
              key: const ValueKey<String>('tender-option-cash'),
              icon: LucideIcons.banknote,
              title: 'Cash',
              subtitle: cashSubtitle,
              enabled: cashEnabled,
              onTap: () => _handleSelect(TenderType.cash),
            ),
            const SizedBox(height: Spacing.md),
            TextButton(
              key: const ValueKey<String>('payment-method-split-btn'),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: PosColors.primary,
              ),
              onPressed: () {
                if (_acquireSingleFlight()) {
                  widget.onOpenSplitPayment();
                }
              },
              child: const Text(
                'Split Payment',
                style: PosTypography.labelLg,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      ),
    );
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
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 68),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.sm),
              child: Row(
                children: <Widget>[
                  IconBadge(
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
