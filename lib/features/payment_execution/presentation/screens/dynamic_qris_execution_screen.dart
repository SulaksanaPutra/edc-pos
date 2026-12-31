import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/notice_strings.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_smooth_step_switcher.dart';
import 'package:pos/core/ui/primitives/pos_status_pill.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/core/utils/date_time_formatter.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/payment_execution/application/qris_cancel_status.dart';
import 'package:pos/features/payment_execution/presentation/widgets/qris_credential_content.dart';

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
    this.onLeave,
    this.cancelStatus = QrisCancelStatus.none,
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
  final VoidCallback? onLeave;
  final QrisCancelStatus cancelStatus;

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

  bool get _isCancelUnconfirmed => cancelStatus == QrisCancelStatus.unconfirmed;

  bool get _isCancelling =>
      cancelStatus == QrisCancelStatus.cancelling || cancelStatus == QrisCancelStatus.cancelled;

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
    final countdown = DateTimeFormatter.formatMinutesSeconds(remainingTtlMs);
    final payload = qrPayload?.trim();
    final number = vaNumber?.trim();
    final bank = vaBank?.trim();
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
                SizedBox(height: Spacing.xs),
                PosCurrencyText(
                  key: const ValueKey<String>('qris-amount-text'),
                  amountMinor: amountMinor,
                  style: PosTypography.displayLg.copyWith(color: PosColors.onSurface),
                ),
                SizedBox(height: Spacing.md),
                if (!_isCancelUnconfirmed)
                  PosInsetContainer(
                    key: ValueKey<String>(_isVirtualAccount ? 'va-details-box' : 'qris-canvas-box'),
                    hasBorder: true,
                    tone: _isExpired ? InsetContainerTone.warning : InsetContainerTone.neutral,
                    child: QrisCredentialContent(
                      isExpired: _isExpired,
                      isAuthorizing: isAuthorizing,
                      isVirtualAccount: _isVirtualAccount,
                      hasActiveCredential: _hasActiveCredential,
                      payload: payload,
                      number: number,
                      bank: bank,
                    ),
                  ),
                if (_isCancelUnconfirmed)
                  PosCalloutBanner(
                    key: const ValueKey<String>('qris-cancel-unconfirmed-banner'),
                    tone: CalloutTone.warning,
                    title: context.strings.payment.cancelUnconfirmed,
                    message: context.strings.payment.codeCancelUnconfirmedHint,
                    isLiveRegion: true,
                  ),
                if (!_isCancelUnconfirmed &&
                    !_isExpired &&
                    activeError != null &&
                    activeError.isNotEmpty) ...<Widget>[
                  SizedBox(height: Spacing.md),
                  PosCalloutBanner(
                    key: const ValueKey<String>('qris-gateway-error-banner'),
                    tone: CalloutTone.warning,
                    title: context.strings.payment.temporarilyUnavailable,
                    message: _friendlyErrorMessage(context.strings.notices, activeError),
                    isLiveRegion: true,
                  ),
                ],
                SizedBox(height: Spacing.md),
                PosSmoothStepSwitcher(
                  animateSize: false,
                  slide: false,
                  crossfade: true,
                  child: _isCancelUnconfirmed
                      ? PosPrimaryButton(
                          key: const ValueKey<String>('qris-cancel-retry-btn'),
                          label: context.strings.payment.cancelAgain,
                          onPressed: onCancel,
                        )
                      : (_isExpired || (!_hasActiveCredential && !isAuthorizing))
                      ? PosPrimaryButton(
                          key: const ValueKey<String>('qris-regenerate-btn'),
                          label: _isExpired
                              ? (_isVirtualAccount
                                    ? context.strings.payment.newVa
                                    : context.strings.payment.newQris)
                              : context.strings.common.tryAgain,
                          onPressed: _isCancelling ? null : onGenerateNewQr,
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
                          onPressed:
                              (!isAuthorizing &&
                                  !_isCancelling &&
                                  _hasActiveCredential &&
                                  canCheckStatus)
                              ? onCheckStatus
                              : null,
                        ),
                ),
                SizedBox(height: Spacing.sm),
                PosSecondaryButton(
                  key: const ValueKey<String>('qris-cancel-btn'),
                  label: _isCancelUnconfirmed
                      ? context.strings.common.backToRegister
                      : _isCancelling
                      ? context.strings.payment.cancellingCard
                      : context.strings.payment.cancelPayment,
                  onPressed: _isCancelUnconfirmed ? onLeave : (_isCancelling ? null : onCancel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
