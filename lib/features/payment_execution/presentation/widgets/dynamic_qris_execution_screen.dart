import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/notice_strings.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_animated_icon.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_qr_canvas.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_smooth_step_switcher.dart';
import 'package:pos/core/ui/primitives/pos_status_pill.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/notice.dart';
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

  String _friendlyErrorMessage(NoticeStrings strings, String raw) {
    final trimmed = raw.trim();
    if (_technicalErrorPattern.hasMatch(trimmed)) {
      return _isVirtualAccount
          ? strings.text(const Notice(NoticeCode.vaUnavailable))
          : strings.text(const Notice(NoticeCode.qrUnavailable));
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
        child: PosSurfaceCard(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        _isVirtualAccount
                            ? context.strings.common.virtualAccount
                            : context.strings.payment.dynamicQris,
                        style: PosTypography.titleMd,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    PosStatusPill(
                      key: const ValueKey<String>('qris-ttl-badge'),
                      label: _isExpired
                          ? context.strings.payment.expiredBadge
                          : context.strings.payment.expiresIn(countdown),
                      tone: _isExpired ? StatusTone.warning : StatusTone.neutral,
                      showDot: false,
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.xs),
                PosCurrencyText(
                  key: const ValueKey<String>('qris-amount-text'),
                  amountMinor: amountMinor,
                  style: PosTypography.displayLg.copyWith(color: PosColors.onSurface),
                ),
                const SizedBox(height: Spacing.md),
                PosInsetContainer(
                  key: ValueKey<String>(_isVirtualAccount ? 'va-details-box' : 'qris-canvas-box'),
                  hasBorder: true,
                  tone: _isExpired ? InsetContainerTone.warning : InsetContainerTone.neutral,
                  child: _buildCredentialContent(
                    context,
                    payload: payload,
                    number: number,
                    bank: bank,
                  ),
                ),
                if (!_isExpired && activeError != null && activeError.isNotEmpty) ...<Widget>[
                  const SizedBox(height: Spacing.md),
                  PosCalloutBanner(
                    key: const ValueKey<String>('qris-gateway-error-banner'),
                    tone: CalloutTone.warning,
                    title: context.strings.payment.temporarilyUnavailable,
                    message: _friendlyErrorMessage(context.strings.notices, activeError),
                    isLiveRegion: true,
                  ),
                ],
                const SizedBox(height: Spacing.md),
                PosSmoothStepSwitcher(
                  animateSize: false,
                  slide: false,
                  crossfade: true,
                  child: (_isExpired || (!_hasActiveCredential && !isAuthorizing))
                      ? PosPrimaryButton(
                          key: const ValueKey<String>('qris-regenerate-btn'),
                          label: _isExpired
                              ? (_isVirtualAccount
                                    ? context.strings.payment.newVa
                                    : context.strings.payment.newQris)
                              : context.strings.common.tryAgain,
                          onPressed: onGenerateNewQr,
                        )
                      : PosPrimaryButton(
                          key: const ValueKey<String>('qris-check-status-btn'),
                          label: isAuthorizing
                              ? (_isVirtualAccount
                                    ? context.strings.payment.generatingVa
                                    : context.strings.payment.requestingQris)
                              : (canCheckStatus
                                    ? context.strings.payment.checkStatus
                                    : context.strings.payment.checkingCooldown),
                          onPressed: (!isAuthorizing && _hasActiveCredential && canCheckStatus)
                              ? onCheckStatus
                              : null,
                        ),
                ),
                const SizedBox(height: Spacing.sm),
                PosSecondaryButton(
                  key: const ValueKey<String>('qris-cancel-btn'),
                  label: context.strings.payment.cancelPayment,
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
            padding: const EdgeInsets.symmetric(vertical: Spacing.lg),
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
                  _isVirtualAccount
                      ? context.strings.payment.vaExpired
                      : context.strings.common.qrExpired,
                  key: const ValueKey<String>('qris-expired-mask'),
                  style: PosTypography.titleMd.copyWith(color: PosColors.onWarningContainer),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: Spacing.xs),
                Text(
                  _isVirtualAccount
                      ? context.strings.payment.newVaHint
                      : context.strings.payment.newQrHint,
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
          padding: const EdgeInsets.symmetric(vertical: Spacing.lg),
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
                _isVirtualAccount
                    ? context.strings.payment.generatingVa
                    : context.strings.payment.requestingQr,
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
          padding: const EdgeInsets.symmetric(vertical: Spacing.lg),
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
                _isVirtualAccount
                    ? context.strings.payment.awaitingVa
                    : context.strings.payment.awaitingQr,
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
      child: PosQrCanvas(
        key: const ValueKey<String>('qris-dynamic-qr-canvas'),
        data: payload ?? '',
        qrSize: 184,
        quietZonePadding: Spacing.sm,
        semanticLabel: context.strings.payment.qrisCodeFor(payload ?? ''),
      ),
    );
  }
}
