import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/callout_banner.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/inset_container.dart';
import 'package:pos/core/ui/primitives/pos_animated_icon.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/qr_canvas.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/core/ui/primitives/status_pill.dart';
import 'package:pos/core/ui/primitives/surface_card.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/features/payment_execution/application/qris_expiry_guard.dart';
import 'package:pos/features/payment_execution/presentation/widgets/virtual_account_details_card.dart';

class DynamicQrisExecutionScreen extends StatelessWidget {
  const DynamicQrisExecutionScreen({
    required this.amountMinor,
    required this.remainingTtlMs,
    required this.canCheckStatus,
    this.tenderType = TenderType.qris,
    this.qrPayload,
    this.vaNumber,
    this.vaBank,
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
  final TenderType tenderType;
  final String? qrPayload;
  final String? vaNumber;
  final String? vaBank;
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

  bool get _isVirtualAccount => tenderType == TenderType.virtualAccount;

  String _friendlyErrorMessage(String raw) {
    final trimmed = raw.trim();
    if (_technicalErrorPattern.hasMatch(trimmed)) {
      return _isVirtualAccount
          ? 'Unable to generate a Virtual Account right now. Please try again.'
          : 'Unable to generate a QR code right now. Please try again.';
    }
    return trimmed;
  }

  bool get _isExpired => remainingTtlMs <= 0;

  bool get _hasActiveCredential {
    if (_isVirtualAccount) {
      final number = vaNumber;
      return number != null && number.trim().isNotEmpty;
    }
    final payload = qrPayload;
    return payload != null && payload.trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final countdown = QrisExpiryGuard.formatCountdown(remainingTtlMs);
    final payload = qrPayload?.trim();
    final number = vaNumber?.trim();
    final trimmedBank = vaBank?.trim();
    final bank = (trimmedBank != null && trimmedBank.isNotEmpty) ? trimmedBank : 'BCA';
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
                    Expanded(
                      child: Text(
                        _isVirtualAccount ? 'Virtual Account' : 'Dynamic QRIS',
                        style: PosTypography.titleMd,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    StatusPill(
                      key: const ValueKey<String>('qris-ttl-badge'),
                      label: _isExpired ? 'Expired 00:00' : 'Expires $countdown',
                      tone: _isExpired ? StatusTone.warning : StatusTone.neutral,
                      showDot: false,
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
                if (_isVirtualAccount)
                  InsetContainer(
                    key: const ValueKey<String>('va-details-box'),
                    hasBorder: true,
                    tone: _isExpired ? InsetContainerTone.warning : InsetContainerTone.neutral,
                    child: _buildCredentialContent(
                      context,
                      payload: payload,
                      number: number,
                      bank: bank,
                    ),
                  )
                else
                  Center(
                    child: SizedBox(
                      width: 248,
                      height: 248,
                      child: InsetContainer(
                        key: const ValueKey<String>('qris-canvas-box'),
                        hasBorder: true,
                        tone: _isExpired ? InsetContainerTone.warning : InsetContainerTone.neutral,
                        child: _buildCredentialContent(
                          context,
                          payload: payload,
                          number: number,
                          bank: bank,
                        ),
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
                if (_isExpired || (!_hasActiveCredential && !isAuthorizing))
                  PrimaryButton(
                    key: const ValueKey<String>('qris-regenerate-btn'),
                    label: _isExpired
                        ? (_isVirtualAccount ? 'Generate New VA' : 'Generate New QRIS')
                        : 'Try Again',
                    onPressed: onGenerateNewQr,
                  )
                else
                  PrimaryButton(
                    key: const ValueKey<String>('qris-check-status-btn'),
                    label: isAuthorizing
                        ? (_isVirtualAccount
                              ? 'Generating Virtual Account...'
                              : 'Requesting Dynamic QRIS...')
                        : (canCheckStatus
                              ? 'Check Payment Status'
                              : 'Checking Status (5s Cooldown)'),
                    onPressed: (!isAuthorizing && _hasActiveCredential && canCheckStatus)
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

  Widget _buildCredentialContent(
    BuildContext context, {
    required String? payload,
    required String? number,
    required String bank,
  }) {
    if (_isExpired) {
      return Semantics(
        key: const ValueKey<String>('qris-expired-banner'),
        liveRegion: true,
        child: Center(
          child: Padding(
            padding: _isVirtualAccount
                ? const EdgeInsets.symmetric(vertical: Spacing.lg)
                : EdgeInsets.zero,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const PosAnimatedIcon(
                  LucideIcons.timerOff,
                  size: PosIconSize.hero,
                  color: PosColors.onWarningContainer,
                ),
                const SizedBox(height: Spacing.sm),
                Text(
                  _isVirtualAccount ? 'Virtual Account Expired' : 'QR Code Expired',
                  key: const ValueKey<String>('qris-expired-mask'),
                  style: PosTypography.titleMd.copyWith(color: PosColors.onWarningContainer),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: Spacing.xs),
                Text(
                  _isVirtualAccount
                      ? 'Generate a new Virtual Account number.'
                      : 'Generate a new QR code.',
                  style: PosTypography.bodyMd.copyWith(color: PosColors.onWarningContainer),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (isAuthorizing) {
      return Center(
        key: const ValueKey<String>('qris-authorizing-spinner'),
        child: Padding(
          padding: _isVirtualAccount
              ? const EdgeInsets.symmetric(vertical: Spacing.lg)
              : EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const PosAnimatedIcon(
                LucideIcons.loaderCircle,
                size: PosIconSize.xxl,
                color: PosColors.primary,
                loop: true,
              ),
              const SizedBox(height: Spacing.sm),
              Text(
                _isVirtualAccount ? 'Generating Virtual Account...' : 'Requesting QR Code...',
                style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    if (!_hasActiveCredential) {
      return Center(
        key: const ValueKey<String>('qris-awaiting-gateway'),
        child: Padding(
          padding: _isVirtualAccount
              ? const EdgeInsets.symmetric(vertical: Spacing.lg)
              : EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const PosAnimatedIcon(
                LucideIcons.cloudOff,
                size: PosIconSize.hero,
                color: PosColors.onWarningContainer,
                loop: true,
              ),
              const SizedBox(height: Spacing.xs),
              Text(
                _isVirtualAccount ? 'Awaiting Virtual Account Number' : 'Awaiting QR Code',
                style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    if (_isVirtualAccount && number != null) {
      return VirtualAccountDetailsCard(bank: bank, vaNumber: number);
    }

    return Center(
      child: QrCanvas(
        key: const ValueKey<String>('qris-dynamic-qr-canvas'),
        data: payload ?? '',
        qrSize: 184,
        quietZonePadding: Spacing.md,
        semanticLabel: 'Dynamic QRIS code for ${payload ?? ''}',
      ),
    );
  }
}
