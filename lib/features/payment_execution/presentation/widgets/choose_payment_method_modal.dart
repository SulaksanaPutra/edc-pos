import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_modal_sheet.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_icon_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:aegistill_mpos/domain/financial/idr_formatter.dart';
import 'package:flutter/material.dart';

/// Canonical Screen 02H Choose Payment Method modal (`#52`) enforcing
/// offline rail disabling, EDC disconnect/offline-cap gating, Cash Rp 50
/// rounding preview, and a 750ms monotonic single-flight tap guard.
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
    return AegisModalSheet.show<void>(
      context: context,
      maxWidth: 480,
      padding: EdgeInsets.zero,
      child: ChoosePaymentMethodModal(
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
        : (!widget.isOnline
              ? (widget.isOfflineCapReached
                    ? 'Offline Mode · Offline Cap Reached'
                    : 'PAX A920 Offline Mode')
              : 'PAX A920 Ready');

    final qrisEnabled = widget.isOnline;
    final qrisSubtitle = widget.isOnline
        ? 'Instant QRIS & E-Wallet verification'
        : 'Unavailable while offline';

    final cashEnabled = !widget.isGuestSelfCheckout;
    final cashRoundedTotal = widget.totalDueMinor + widget.cashRoundingDeltaMinor;
    final cashSubtitle = widget.isGuestSelfCheckout
        ? 'Cashless rails only in Self-Checkout mode'
        : widget.cashRoundingDeltaMinor == 0
        ? 'Exact amount, no rounding adjustment'
        : 'Cash rounding (50 IDR): ${IdrFormatter.format(cashRoundedTotal)}';

    final isCustomer = widget.isGuestSelfCheckout;

    return AegisModalSheet(
      maxWidth: 480,
      title: isCustomer ? 'Select Payment Method' : 'Choose Payment Method',
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AegisInsetContainer(
              hasBorder: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    isCustomer ? 'TOTAL TO PAY' : 'TOTAL DUE · ORDER ${widget.orderNumber}',
                    style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
                  ),
                  const SizedBox(height: AegisSpacing.xs),
                  AegisCurrencyText(
                    key: const ValueKey<String>('payment-method-total-due'),
                    amountMinor: widget.totalDueMinor,
                    style: AegisTypography.displayLg,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AegisSpacing.md),
            _TenderOptionCard(
              key: const ValueKey<String>('tender-option-edc'),
              icon: Icons.credit_card_rounded,
              title: isCustomer ? 'Card (Tap or Insert)' : 'EDC Card (Chip or Tap)',
              subtitle: isCustomer ? 'Debit or credit card on the reader' : edcSubtitle,
              enabled: edcEnabled,
              onTap: () => _handleSelect(TenderType.edcCard),
            ),
            const SizedBox(height: AegisSpacing.sm),
            _TenderOptionCard(
              key: const ValueKey<String>('tender-option-qris'),
              icon: Icons.qr_code_2_rounded,
              title: isCustomer ? 'QRIS / E-Wallet' : 'Dynamic QRIS / E-Wallet',
              subtitle: isCustomer ? 'Scan QR with your banking or wallet app' : qrisSubtitle,
              enabled: qrisEnabled,
              onTap: () => _handleSelect(TenderType.qris),
            ),
            if (!isCustomer) ...<Widget>[
              const SizedBox(height: AegisSpacing.sm),
              _TenderOptionCard(
                key: const ValueKey<String>('tender-option-cash'),
                icon: Icons.payments_outlined,
                title: 'Cash',
                subtitle: cashSubtitle,
                enabled: cashEnabled,
                onTap: () => _handleSelect(TenderType.cash),
              ),
              const SizedBox(height: AegisSpacing.md),
              TextButton(
                key: const ValueKey<String>('payment-method-split-btn'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: AegisColors.primary,
                ),
                onPressed: () {
                  if (_acquireSingleFlight()) {
                    widget.onOpenSplitPayment();
                  }
                },
                child: const Text(
                  'Split Payment',
                  style: AegisTypography.labelLg,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TenderOptionCard extends StatelessWidget {
  const _TenderOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: '$title, $subtitle',
      child: Material(
        color: enabled ? AegisColors.surfaceContainer : AegisColors.surfaceSubtle,
        shape: const RoundedRectangleBorder(
          borderRadius: AegisRadii.controlRadius,
          side: BorderSide(color: AegisColors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 68),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AegisSpacing.md,
                vertical: AegisSpacing.sm,
              ),
              child: Row(
                children: <Widget>[
                  AegisIconBadge(
                    icon: icon,
                    tone: enabled
                        ? AegisIconBadgeTone.primarySoft
                        : AegisIconBadgeTone.neutralSubtle,
                  ),
                  const SizedBox(width: AegisSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          title,
                          style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
                        ),
                        const SizedBox(height: AegisSpacing.xs),
                        Text(
                          subtitle,
                          style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurface),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    enabled ? Icons.chevron_right_rounded : Icons.lock_outline_rounded,
                    color: AegisColors.onSurface,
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
