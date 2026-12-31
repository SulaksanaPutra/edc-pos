import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/payment_strings.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_icon_badge.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_status_pill.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/features/payment_execution/application/edc_card_phase.dart';

class EdcCardExecutionScreen extends StatelessWidget {
  const EdcCardExecutionScreen({
    required this.amountMinor,
    required this.phase,
    required this.idempotencyKey,
    this.isVelocityLocked = false,
    this.terminalErrorMessage,
    this.onRetryWithIdempotencyKey,
    this.onCancel,
    super.key,
  });

  final int amountMinor;
  final EdcCardPhase phase;
  final String idempotencyKey;
  final bool isVelocityLocked;
  final String? terminalErrorMessage;
  final ValueChanged<String>? onRetryWithIdempotencyKey;
  final VoidCallback? onCancel;

  bool get _isHardLocked => phase == EdcCardPhase.readingChip || phase == EdcCardPhase.authorizing;

  static final RegExp _rawErrorCodePattern = RegExp(r'\s*\([A-Z]{2,}-\d+\)');

  String? get _sanitizedTerminalErrorMessage {
    final raw = terminalErrorMessage?.trim();
    if (raw == null || raw.isEmpty) return null;
    final cleaned = raw
        .replaceAll(_rawErrorCodePattern, '')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();
    return cleaned.isEmpty ? null : cleaned;
  }

  bool get _hasTerminalError => _sanitizedTerminalErrorMessage != null;

  bool get _isFaultState =>
      phase == EdcCardPhase.cardRemovedEarly ||
      phase == EdcCardPhase.multiCardCollision ||
      _hasTerminalError;

  bool get _showTerminalErrorInMainCard =>
      _hasTerminalError &&
      phase != EdcCardPhase.cardRemovedEarly &&
      phase != EdcCardPhase.multiCardCollision;

  bool get _isDeclinedError {
    final message = _sanitizedTerminalErrorMessage;
    return message != null && message.toUpperCase().startsWith('DECLINED');
  }

  String _terminalErrorSubtitle(PaymentStrings strings) {
    final message = _sanitizedTerminalErrorMessage ?? '';
    final normalized = message.toLowerCase();
    if (_isDeclinedError) {
      if (normalized.contains('insufficient')) {
        return strings.tryAnotherCard;
      }
      if (normalized.contains('expired')) {
        return strings.cardNotUsable;
      }
      if (normalized.contains('pin')) {
        return strings.cardNotVerified;
      }
      if (normalized.contains('limit')) {
        return strings.cardNotApproved;
      }
      if (normalized.contains('cancel')) {
        return strings.cancelledOnTerminal;
      }
      return strings.issuerDeclined;
    }
    if (normalized.contains('cancel')) {
      return strings.cancelledOnTerminal;
    }
    if (normalized.contains('disconnect') || normalized.contains('unreachable')) {
      return strings.terminalDisconnected;
    }
    if (normalized.contains('chip pull') || normalized.contains('removed')) {
      return strings.cardRemovedHint;
    }
    return normalized.isEmpty ? strings.tryAnotherCard : strings.terminalProblem;
  }

  String _headline(PaymentStrings strings) {
    if (_showTerminalErrorInMainCard) {
      return _isDeclinedError ? strings.cardDeclined : strings.edcAttention;
    }
    return switch (phase) {
      EdcCardPhase.waitingForCard => strings.waitingForCard,
      EdcCardPhase.readingChip => strings.readingChip,
      EdcCardPhase.authorizing => strings.authorizingIssuer,
      EdcCardPhase.cardRemovedEarly => strings.cardRemovedEarly,
      EdcCardPhase.multiCardCollision => strings.multipleCards,
      EdcCardPhase.offlineQueued => strings.offlineQueued,
    };
  }

  String _subtitle(PaymentStrings strings) {
    if (_showTerminalErrorInMainCard) {
      return _terminalErrorSubtitle(strings);
    }
    return switch (phase) {
      EdcCardPhase.waitingForCard => strings.waitingForCardHint,
      EdcCardPhase.readingChip => strings.readingChipHint,
      EdcCardPhase.authorizing => strings.authorizingHint,
      EdcCardPhase.cardRemovedEarly => strings.cardRemovedHint,
      EdcCardPhase.multiCardCollision => strings.multipleCardsHint,
      EdcCardPhase.offlineQueued => strings.offlineQueuedHint,
    };
  }

  IconData get _icon {
    if (_showTerminalErrorInMainCard) {
      return LucideIcons.triangleAlert;
    }
    return switch (phase) {
      EdcCardPhase.waitingForCard => LucideIcons.nfc,
      EdcCardPhase.readingChip => LucideIcons.cpu,
      EdcCardPhase.authorizing => LucideIcons.clock,
      EdcCardPhase.cardRemovedEarly => LucideIcons.triangleAlert,
      EdcCardPhase.multiCardCollision => LucideIcons.layers,
      EdcCardPhase.offlineQueued => LucideIcons.cloudUpload,
    };
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.payment;
    return PopScope(
      canPop: !_isHardLocked,
      child: Center(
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
                          strings.edcCardPayment,
                          style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      PosStatusPill(
                        key: const ValueKey<String>('edc-phase-badge'),
                        label: _isHardLocked ? strings.locked : strings.emvNfc,
                        tone: _isFaultState ? StatusTone.warning : StatusTone.neutral,
                        showDot: false,
                      ),
                    ],
                  ),
                  const SizedBox(height: Spacing.xs),
                  PosCurrencyText(
                    key: const ValueKey<String>('edc-amount-text'),
                    amountMinor: amountMinor,
                    style: PosTypography.displayLg.copyWith(color: PosColors.onSurface),
                  ),
                  const SizedBox(height: Spacing.md),
                  PosInsetContainer(
                    hasBorder: true,
                    tone: _isFaultState ? InsetContainerTone.warning : InsetContainerTone.neutral,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        PosIconBadge(
                          icon: _icon,
                          tone: _isFaultState
                              ? IconBadgeTone.warningSoft
                              : IconBadgeTone.primarySoft,
                          size: IconBadgeSize.xl,
                          shape: IconBadgeShape.circle,
                          animate: true,
                          loop: !_isFaultState,
                          pulseRing: !_isFaultState,
                        ),
                        const SizedBox(height: Spacing.sm),
                        AnimatedSwitcher(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : Motion.surfaceEnter,
                          switchInCurve: Motion.surfaceEnterCurve,
                          switchOutCurve: Motion.surfaceExitCurve,
                          child: Column(
                            key: ValueKey<String>('${_headline(strings)}|${_subtitle(strings)}'),
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                _headline(strings),
                                key: const ValueKey<String>('edc-phase-headline'),
                                style: PosTypography.titleMd.copyWith(
                                  color: _isFaultState
                                      ? PosColors.onWarningContainer
                                      : PosColors.onSurface,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: Spacing.xs),
                              Text(
                                _subtitle(strings),
                                style: PosTypography.bodyMd.copyWith(
                                  color: _isFaultState
                                      ? PosColors.onWarningContainer
                                      : PosColors.onSurface,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isVelocityLocked) ...<Widget>[
                    const SizedBox(height: Spacing.md),
                    PosCalloutBanner(
                      key: const ValueKey<String>('edc-velocity-guard-banner'),
                      tone: CalloutTone.warning,
                      title: strings.attemptLimit,
                      message: strings.attemptLimitMessage,
                      isLiveRegion: true,
                    ),
                  ],
                  const SizedBox(height: Spacing.md),
                  if (_isFaultState)
                    PosPrimaryButton(
                      key: const ValueKey<String>('edc-idempotent-retry-btn'),
                      label: strings.retryCardRead,
                      onPressed: isVelocityLocked || onRetryWithIdempotencyKey == null
                          ? null
                          : () => onRetryWithIdempotencyKey?.call(idempotencyKey),
                    ),
                  if (_isFaultState) const SizedBox(height: Spacing.sm),
                  PosSecondaryButton(
                    key: const ValueKey<String>('edc-cancel-btn'),
                    label: strings.cancelTransaction,
                    onPressed: _isHardLocked ? null : onCancel,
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
