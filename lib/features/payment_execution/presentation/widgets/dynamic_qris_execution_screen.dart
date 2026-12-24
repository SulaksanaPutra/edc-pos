import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:aegistill_mpos/features/payment_execution/application/qris_expiry_guard.dart';
import 'package:flutter/material.dart';

/// Canonical Screen 03B Dynamic QRIS / E-Wallet Canvas (`#61`).
class DynamicQrisExecutionScreen extends StatelessWidget {
  const DynamicQrisExecutionScreen({
    required this.amountMinor,
    required this.remainingTtlMs,
    required this.canCheckStatus,
    this.qrPayload = '00020101021226580014ID.CO.QRIS.WWW',
    this.qrCanvas,
    this.onCheckStatus,
    this.onGenerateNewQr,
    this.onCancel,
    super.key,
  });

  final int amountMinor;
  final int remainingTtlMs;
  final bool canCheckStatus;
  final String qrPayload;
  final Widget? qrCanvas;
  final VoidCallback? onCheckStatus;
  final VoidCallback? onGenerateNewQr;
  final VoidCallback? onCancel;

  static const List<String> _supportedRails = <String>['QRIS', 'GoPay', 'OVO', 'Dana', 'ShopeePay'];

  bool get _isExpired => remainingTtlMs <= 0;

  @override
  Widget build(BuildContext context) {
    final countdown = QrisExpiryGuard.formatCountdown(remainingTtlMs);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: AegisSurfaceCard(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'Dynamic QRIS / E-Wallet',
                        style: AegisTypography.titleMd,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DecoratedBox(
                      key: const ValueKey<String>('qris-ttl-badge'),
                      decoration: BoxDecoration(
                        color: _isExpired
                            ? AegisColors.warningContainer
                            : AegisColors.surfaceContainer,
                        borderRadius: AegisRadii.pillRadius,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AegisSpacing.sm,
                          vertical: AegisSpacing.xs,
                        ),
                        child: Text(
                          _isExpired ? 'Expired 00:00' : 'Expires $countdown',
                          style: AegisTypography.labelSm.copyWith(
                            color: _isExpired
                                ? AegisColors.onWarningContainer
                                : AegisColors.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AegisSpacing.xs),
                AegisCurrencyText(
                  key: const ValueKey<String>('qris-amount-text'),
                  amountMinor: amountMinor,
                  style: AegisTypography.displayLg.copyWith(color: AegisColors.onSurface),
                ),
                const SizedBox(height: AegisSpacing.md),
                Center(
                  child: SizedBox(
                    width: 240,
                    height: 240,
                    child: AegisInsetContainer(
                      key: const ValueKey<String>('qris-canvas-box'),
                      hasBorder: true,
                      child: _isExpired
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  const Icon(
                                    Icons.timer_off_rounded,
                                    size: 48,
                                    color: AegisColors.onWarningContainer,
                                  ),
                                  const SizedBox(height: AegisSpacing.xs),
                                  Text(
                                    'QR Code Expired',
                                    key: const ValueKey<String>('qris-expired-mask'),
                                    style: AegisTypography.titleMd.copyWith(
                                      color: AegisColors.onSurface,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            )
                          : (qrCanvas ??
                                Center(
                                  child: Semantics(
                                    label: 'Dynamic QRIS code for $qrPayload',
                                    child: const Icon(
                                      Icons.qr_code_2_rounded,
                                      size: 168,
                                      color: AegisColors.onSurface,
                                    ),
                                  ),
                                )),
                    ),
                  ),
                ),
                const SizedBox(height: AegisSpacing.md),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: AegisSpacing.xs,
                  runSpacing: AegisSpacing.xs,
                  children: <Widget>[
                    for (final rail in _supportedRails)
                      DecoratedBox(
                        decoration: const BoxDecoration(
                          color: AegisColors.surfaceContainer,
                          borderRadius: AegisRadii.pillRadius,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AegisSpacing.sm,
                            vertical: AegisSpacing.xs,
                          ),
                          child: Text(
                            rail,
                            style: AegisTypography.labelSm.copyWith(color: AegisColors.onSurface),
                          ),
                        ),
                      ),
                  ],
                ),
                if (_isExpired) ...<Widget>[
                  const SizedBox(height: AegisSpacing.md),
                  const AegisCalloutBanner(
                    key: ValueKey<String>('qris-expired-banner'),
                    tone: AegisCalloutTone.warning,
                    title: 'QRIS Code Expired at 00:00',
                    message:
                        'Late webhook listener remains active for 60s to log any late payment safely.',
                    isLiveRegion: true,
                  ),
                ],
                const SizedBox(height: AegisSpacing.md),
                if (_isExpired)
                  AegisPrimaryButton(
                    key: const ValueKey<String>('qris-regenerate-btn'),
                    label: 'Generate New QRIS',
                    onPressed: onGenerateNewQr,
                  )
                else
                  AegisPrimaryButton(
                    key: const ValueKey<String>('qris-check-status-btn'),
                    label: canCheckStatus
                        ? 'Check Payment Status'
                        : 'Checking Status (5s Cooldown)',
                    onPressed: canCheckStatus ? onCheckStatus : null,
                  ),
                const SizedBox(height: AegisSpacing.sm),
                AegisSecondaryButton(
                  key: const ValueKey<String>('qris-cancel-btn'),
                  label: 'Cancel Payment',
                  onPressed: onCancel,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
