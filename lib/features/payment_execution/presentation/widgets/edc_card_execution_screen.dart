import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_icon_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:aegistill_mpos/features/payment_execution/application/edc_card_phase.dart';
import 'package:flutter/material.dart';

/// Canonical Screen 03A EDC Card EMV/NFC Execution Surface (`#60`).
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

  bool get _showTerminalErrorBanner =>
      _hasTerminalError &&
      phase != EdcCardPhase.cardRemovedEarly &&
      phase != EdcCardPhase.multiCardCollision;

  String get _headline {
    return switch (phase) {
      EdcCardPhase.waitingForCard => 'Waiting for Card',
      EdcCardPhase.readingChip => 'Reading Chip: Do Not Remove',
      EdcCardPhase.authorizing => 'Authorizing with Card Issuer',
      EdcCardPhase.cardRemovedEarly => 'Card Removed Too Early',
      EdcCardPhase.multiCardCollision => 'Multiple Cards Detected',
      EdcCardPhase.offlineQueued => 'Queued for Offline EDC Approval',
    };
  }

  String get _subtitle {
    return switch (phase) {
      EdcCardPhase.waitingForCard => 'Tap, insert, or swipe card on the terminal.',
      EdcCardPhase.readingChip => 'Keep the card steady. Do not remove.',
      EdcCardPhase.authorizing => 'Processing payment. Please wait.',
      EdcCardPhase.cardRemovedEarly => 'Re-insert or tap the card to try again.',
      EdcCardPhase.multiCardCollision => 'Tap only one card at a time.',
      EdcCardPhase.offlineQueued => 'Saved offline. Will sync when connected.',
    };
  }

  IconData get _icon {
    return switch (phase) {
      EdcCardPhase.waitingForCard => Icons.contactless_rounded,
      EdcCardPhase.readingChip => Icons.memory_rounded,
      EdcCardPhase.authorizing => Icons.lock_clock_rounded,
      EdcCardPhase.cardRemovedEarly => Icons.warning_amber_rounded,
      EdcCardPhase.multiCardCollision => Icons.layers_clear_rounded,
      EdcCardPhase.offlineQueued => Icons.cloud_queue_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isHardLocked,
      child: Center(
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
                      Expanded(
                        child: Text(
                          'EDC Card Payment',
                          style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DecoratedBox(
                        key: const ValueKey<String>('edc-phase-badge'),
                        decoration: BoxDecoration(
                          color: _isFaultState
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
                            _isHardLocked ? 'Locked' : 'EMV / NFC',
                            style: AegisTypography.labelSm.copyWith(
                              color: _isFaultState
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
                    key: const ValueKey<String>('edc-amount-text'),
                    amountMinor: amountMinor,
                    style: AegisTypography.displayLg.copyWith(color: AegisColors.onSurface),
                  ),
                  const SizedBox(height: AegisSpacing.md),
                  AegisInsetContainer(
                    hasBorder: true,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        AegisIconBadge(
                          icon: _icon,
                          size: AegisIconBadgeSize.xl,
                          shape: AegisIconBadgeShape.circle,
                        ),
                        const SizedBox(height: AegisSpacing.sm),
                        Text(
                          _headline,
                          key: const ValueKey<String>('edc-phase-headline'),
                          style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AegisSpacing.xs),
                        Text(
                          _subtitle,
                          style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurface),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  if (_sanitizedTerminalErrorMessage case final errorMessage?
                      when _showTerminalErrorBanner) ...<Widget>[
                    const SizedBox(height: AegisSpacing.md),
                    AegisCalloutBanner(
                      key: const ValueKey<String>('edc-fault-banner'),
                      tone: AegisCalloutTone.warning,
                      title: 'EDC Terminal Attention Required',
                      message: errorMessage,
                      isLiveRegion: true,
                    ),
                  ],
                  if (isVelocityLocked) ...<Widget>[
                    const SizedBox(height: AegisSpacing.md),
                    const AegisCalloutBanner(
                      key: ValueKey<String>('edc-velocity-guard-banner'),
                      tone: AegisCalloutTone.warning,
                      title: 'Card Attempt Limit Reached',
                      message: 'More than 3 card attempts within 60 seconds. Wait before retrying.',
                      isLiveRegion: true,
                    ),
                  ],
                  const SizedBox(height: AegisSpacing.md),
                  if (_isFaultState)
                    AegisPrimaryButton(
                      key: const ValueKey<String>('edc-idempotent-retry-btn'),
                      label: 'Retry Card Read',
                      onPressed: isVelocityLocked || onRetryWithIdempotencyKey == null
                          ? null
                          : () => onRetryWithIdempotencyKey?.call(idempotencyKey),
                    ),
                  if (_isFaultState) const SizedBox(height: AegisSpacing.sm),
                  AegisSecondaryButton(
                    key: const ValueKey<String>('edc-cancel-btn'),
                    label: 'Cancel Transaction',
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
