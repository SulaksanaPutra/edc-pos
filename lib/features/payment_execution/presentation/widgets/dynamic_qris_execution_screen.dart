import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/callout_banner.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/inset_container.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/qr_canvas.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/core/ui/primitives/surface_card.dart';
import 'package:pos/features/payment_execution/application/qris_expiry_guard.dart';

class DynamicQrisExecutionScreen extends StatelessWidget {
  const DynamicQrisExecutionScreen({
    required this.amountMinor,
    required this.remainingTtlMs,
    required this.canCheckStatus,
    this.qrPayload,
    this.gatewayIntentId,
    this.isAuthorizing = false,
    this.errorMessage,
    this.onCheckStatus,
    this.onGenerateNewQr,
    this.onCancel,
    super.key,
  });

  final int amountMinor;
  final int remainingTtlMs;
  final bool canCheckStatus;
  final String? qrPayload;
  final String? gatewayIntentId;
  final bool isAuthorizing;
  final String? errorMessage;
  final VoidCallback? onCheckStatus;
  final VoidCallback? onGenerateNewQr;
  final VoidCallback? onCancel;

  static final RegExp _technicalErrorPattern = RegExp(
    r'\b(webhook|settlement|intent|gateway)\b',
    caseSensitive: false,
  );

  String _friendlyErrorMessage(String raw) {
    final trimmed = raw.trim();
    if (_technicalErrorPattern.hasMatch(trimmed)) {
      return 'Unable to generate a QR code right now. Please try again.';
    }
    return trimmed;
  }

  bool get _isExpired => remainingTtlMs <= 0;

  bool get _hasQrPayload {
    final payload = qrPayload;
    return payload != null && payload.trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final countdown = QrisExpiryGuard.formatCountdown(remainingTtlMs);
    final payload = qrPayload?.trim();
    final activeError = errorMessage;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: SurfaceCard(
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
                        style: PosTypography.titleMd,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DecoratedBox(
                      key: const ValueKey<String>('qris-ttl-badge'),
                      decoration: BoxDecoration(
                        color: _isExpired ? PosColors.warningContainer : PosColors.surfaceContainer,
                        borderRadius: Radii.pillRadius,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Spacing.sm,
                          vertical: Spacing.xs,
                        ),
                        child: Text(
                          _isExpired ? 'Expired 00:00' : 'Expires $countdown',
                          style: PosTypography.labelSm.copyWith(
                            color: _isExpired ? PosColors.onWarningContainer : PosColors.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.xs),
                CurrencyText(
                  key: const ValueKey<String>('qris-amount-text'),
                  amountMinor: amountMinor,
                  style: PosTypography.displayLg.copyWith(color: PosColors.onSurface),
                ),
                const SizedBox(height: Spacing.md),
                Center(
                  child: SizedBox(
                    width: 248,
                    height: 248,
                    child: InsetContainer(
                      key: const ValueKey<String>('qris-canvas-box'),
                      hasBorder: true,
                      tone: _isExpired ? InsetContainerTone.warning : InsetContainerTone.neutral,
                      child: _buildCanvasContent(payload),
                    ),
                  ),
                ),
                if (!_isExpired && activeError != null && activeError.isNotEmpty) ...<Widget>[
                  const SizedBox(height: Spacing.md),
                  CalloutBanner(
                    key: const ValueKey<String>('qris-gateway-error-banner'),
                    tone: CalloutTone.warning,
                    title: 'Payment Temporarily Unavailable',
                    message: _friendlyErrorMessage(activeError),
                    isLiveRegion: true,
                  ),
                ],
                const SizedBox(height: Spacing.md),
                if (_isExpired || (!_hasQrPayload && !isAuthorizing))
                  PrimaryButton(
                    key: const ValueKey<String>('qris-regenerate-btn'),
                    label: _isExpired ? 'Generate New QRIS' : 'Try Again',
                    onPressed: onGenerateNewQr,
                  )
                else
                  PrimaryButton(
                    key: const ValueKey<String>('qris-check-status-btn'),
                    label: isAuthorizing
                        ? 'Requesting Dynamic QRIS...'
                        : (canCheckStatus
                              ? 'Check Payment Status'
                              : 'Checking Status (5s Cooldown)'),
                    onPressed: (!isAuthorizing && _hasQrPayload && canCheckStatus)
                        ? onCheckStatus
                        : null,
                  ),
                const SizedBox(height: Spacing.sm),
                SecondaryButton(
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

  Widget _buildCanvasContent(String? payload) {
    if (_isExpired) {
      return Semantics(
        key: const ValueKey<String>('qris-expired-banner'),
        liveRegion: true,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                LucideIcons.timerOff,
                size: PosIconSize.hero,
                color: PosColors.onWarningContainer,
              ),
              const SizedBox(height: Spacing.sm),
              Text(
                'QR Code Expired',
                key: const ValueKey<String>('qris-expired-mask'),
                style: PosTypography.titleMd.copyWith(color: PosColors.onWarningContainer),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: Spacing.xs),
              Text(
                'Generate a new QR code.',
                style: PosTypography.bodyMd.copyWith(color: PosColors.onWarningContainer),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    if (isAuthorizing) {
      return Center(
        key: const ValueKey<String>('qris-authorizing-spinner'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const CircularProgressIndicator(color: PosColors.primary),
            const SizedBox(height: Spacing.sm),
            Text(
              'Contacting Payment Gateway...',
              style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    if (payload == null || payload.isEmpty) {
      return Center(
        key: const ValueKey<String>('qris-awaiting-gateway'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              LucideIcons.cloudOff,
              size: PosIconSize.hero,
              color: PosColors.onWarningContainer,
            ),
            const SizedBox(height: Spacing.xs),
            Text(
              'Awaiting Gateway QR Payload',
              style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Center(
      child: QrCanvas(
        key: const ValueKey<String>('qris-dynamic-qr-canvas'),
        data: payload,
        qrSize: 184,
        quietZonePadding: Spacing.md,
        semanticLabel: 'Dynamic QRIS code for $payload',
      ),
    );
  }
}
