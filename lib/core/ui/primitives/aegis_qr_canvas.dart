import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Canonical QR sizing presets from `docs/ui-contract.md` Section 2.1.
enum AegisQrSizeVariant {
  /// Dynamic QRIS payment display (`224dp` QR inside a `24dp` quiet zone).
  qris,

  /// Digital receipt URL or offline payload (`176dp` QR, `20dp` quiet zone).
  receipt,
}

/// Pure UI high-contrast vector QR canvas wrapped in a `#FFFFFF` quiet zone.
///
/// Uses `qr_flutter` with a `#E5E5EA` hairline border, optional center shield
/// badge (automatically elevating error correction to level H), and an expired
/// `00:00` mask overlay when TTL expires.
class AegisQrCanvas extends StatelessWidget {
  const AegisQrCanvas({
    required this.data,
    super.key,
    this.sizeVariant = AegisQrSizeVariant.qris,
    this.qrSize,
    this.quietZonePadding,
    this.showCenterShieldBadge = false,
    this.isExpired = false,
    this.expiredLabel = '00:00',
    this.expiredCaption = 'QR Code Expired',
    this.semanticLabel,
  });

  /// Payload encoded into the QR matrix.
  final String data;

  /// Canonical size preset (`qris`: 224dp, `receipt`: 176dp).
  final AegisQrSizeVariant sizeVariant;

  /// Optional explicit QR matrix dimension overriding [sizeVariant].
  final double? qrSize;

  /// Optional quiet-zone padding overriding the preset (`24dp` / `20dp`).
  final double? quietZonePadding;

  /// Renders a centered shield badge over the QR matrix when active.
  final bool showCenterShieldBadge;

  /// Renders the expired mask overlay when the QR TTL reaches zero.
  final bool isExpired;

  /// Tabular countdown text shown in the expired overlay.
  final String expiredLabel;

  /// Secondary caption shown below [expiredLabel] when expired.
  final String expiredCaption;

  /// Accessibility label describing the QR canvas.
  final String? semanticLabel;

  double get _resolvedQrSize {
    final override = qrSize;
    if (override != null) {
      return override;
    }
    return switch (sizeVariant) {
      AegisQrSizeVariant.qris => 224,
      AegisQrSizeVariant.receipt => 176,
    };
  }

  double get _resolvedQuietZone {
    final override = quietZonePadding;
    if (override != null) {
      return override;
    }
    return switch (sizeVariant) {
      AegisQrSizeVariant.qris => AegisSpacing.section,
      AegisQrSizeVariant.receipt => AegisSpacing.xl,
    };
  }

  @override
  Widget build(BuildContext context) {
    final resolvedSize = _resolvedQrSize;
    final resolvedQuietZone = _resolvedQuietZone;
    final errorLevel = showCenterShieldBadge ? QrErrorCorrectLevel.H : QrErrorCorrectLevel.M;
    final resolvedSemanticLabel =
        semanticLabel ?? (isExpired ? '$expiredCaption ($expiredLabel)' : 'Scannable QR code');

    return Semantics(
      container: true,
      image: !isExpired,
      label: resolvedSemanticLabel,
      child: DecoratedBox(
        key: const ValueKey<String>('aegis-qr-quiet-zone'),
        decoration: BoxDecoration(
          color: AegisColors.surfaceContainer,
          borderRadius: AegisRadii.cardRadius,
          border: Border.all(color: AegisColors.outlineVariant),
        ),
        child: Padding(
          padding: EdgeInsets.all(resolvedQuietZone),
          child: SizedBox(
            width: resolvedSize,
            height: resolvedSize,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                QrImageView(
                  data: data,
                  size: resolvedSize,
                  padding: EdgeInsets.zero,
                  backgroundColor: AegisColors.surfaceContainer,
                  errorCorrectionLevel: errorLevel,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: AegisColors.onSurface,
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: AegisColors.onSurface,
                  ),
                ),
                if (showCenterShieldBadge && !isExpired)
                  DecoratedBox(
                    key: const ValueKey<String>('aegis-qr-shield-badge'),
                    decoration: BoxDecoration(
                      color: AegisColors.surfaceContainer,
                      borderRadius: AegisRadii.smRadius,
                      border: Border.all(color: AegisColors.outlineVariant),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(AegisSpacing.xs),
                      child: Icon(Icons.shield_rounded, size: 20, color: AegisColors.primary),
                    ),
                  ),
                if (isExpired)
                  Positioned.fill(
                    child: DecoratedBox(
                      key: const ValueKey<String>('aegis-qr-expired-overlay'),
                      decoration: BoxDecoration(
                        color: AegisColors.surfaceContainer.withValues(alpha: 0.92),
                        borderRadius: AegisRadii.smRadius,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Text(
                            expiredLabel,
                            style: AegisTypography.displayLgMobile.copyWith(
                              color: AegisColors.error,
                              fontFeatures: AegisTypography.tabularFeatures,
                            ),
                          ),
                          const SizedBox(height: AegisSpacing.xs),
                          Text(
                            expiredCaption,
                            textAlign: TextAlign.center,
                            style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
