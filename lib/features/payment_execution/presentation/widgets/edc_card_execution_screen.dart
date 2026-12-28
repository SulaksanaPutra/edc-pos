import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/callout_banner.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/icon_badge.dart';
import 'package:pos/core/ui/primitives/inset_container.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/core/ui/primitives/surface_card.dart';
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
    return PopScope(
      canPop: !_isHardLocked,
      child: Center(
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
                          'EDC Card Payment',
                          style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DecoratedBox(
                        key: const ValueKey<String>('edc-phase-badge'),
                        decoration: BoxDecoration(
                          color: _isFaultState
                              ? PosColors.warningContainer
                              : PosColors.surfaceContainer,
                          borderRadius: Radii.pillRadius,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Spacing.sm,
                            vertical: Spacing.xs,
                          ),
                          child: Text(
                            _isHardLocked ? 'Locked' : 'EMV / NFC',
                            style: PosTypography.labelSm.copyWith(
                              color: _isFaultState
                                  ? PosColors.onWarningContainer
                                  : PosColors.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Spacing.xs),
                  CurrencyText(
                    key: const ValueKey<String>('edc-amount-text'),
                    amountMinor: amountMinor,
                    style: PosTypography.displayLg.copyWith(color: PosColors.onSurface),
                  ),
                  const SizedBox(height: Spacing.md),
                  InsetContainer(
                    hasBorder: true,
                    tone: _isFaultState ? InsetContainerTone.warning : InsetContainerTone.neutral,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        IconBadge(
                          icon: _icon,
                          tone: _isFaultState
                              ? IconBadgeTone.warningSoft
                              : IconBadgeTone.primarySoft,
                          size: IconBadgeSize.xl,
                          shape: IconBadgeShape.circle,
                        ),
                        const SizedBox(height: Spacing.sm),
                        Text(
                          _headline,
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
                          _subtitle,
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
                  if (_sanitizedTerminalErrorMessage case final errorMessage?
                      when _showTerminalErrorBanner) ...<Widget>[
                    const SizedBox(height: Spacing.md),
                    CalloutBanner(
                      key: const ValueKey<String>('edc-fault-banner'),
                      tone: CalloutTone.warning,
                      title: 'EDC Terminal Attention Required',
                      message: errorMessage,
                      isLiveRegion: true,
                    ),
                  ],
                  if (isVelocityLocked) ...<Widget>[
                    const SizedBox(height: Spacing.md),
                    const CalloutBanner(
                      key: ValueKey<String>('edc-velocity-guard-banner'),
                      tone: CalloutTone.warning,
                      title: 'Card Attempt Limit Reached',
                      message: 'More than 3 card attempts within 60 seconds. Wait before retrying.',
                      isLiveRegion: true,
                    ),
                  ],
                  const SizedBox(height: Spacing.md),
                  if (_isFaultState)
                    PrimaryButton(
                      key: const ValueKey<String>('edc-idempotent-retry-btn'),
                      label: 'Retry Card Read',
                      onPressed: isVelocityLocked || onRetryWithIdempotencyKey == null
                          ? null
                          : () => onRetryWithIdempotencyKey?.call(idempotencyKey),
                    ),
                  if (_isFaultState) const SizedBox(height: Spacing.sm),
                  SecondaryButton(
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
