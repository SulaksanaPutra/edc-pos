import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:qr_flutter/qr_flutter.dart';

enum QrSizeVariant { qris, receipt }

class PosQrCanvas extends StatelessWidget {
  const PosQrCanvas({
    required this.data,
    super.key,
    this.sizeVariant = QrSizeVariant.qris,
    this.qrSize,
    this.quietZonePadding,
    this.showCenterShieldBadge = false,
    this.isExpired = false,
    this.expiredLabel = '00:00',
    this.expiredCaption,
    this.semanticLabel,
  });

  final String data;

  final QrSizeVariant sizeVariant;

  final double? qrSize;

  final double? quietZonePadding;

  final bool showCenterShieldBadge;

  final bool isExpired;

  final String expiredLabel;

  final String? expiredCaption;

  final String? semanticLabel;

  double get _resolvedQrSize {
    final override = qrSize;
    if (override != null) {
      return override;
    }
    return switch (sizeVariant) {
      QrSizeVariant.qris => 224,
      QrSizeVariant.receipt => 176,
    };
  }

  double get _resolvedQuietZone {
    final override = quietZonePadding;
    if (override != null) {
      return override;
    }
    return switch (sizeVariant) {
      QrSizeVariant.qris => Spacing.section,
      QrSizeVariant.receipt => Spacing.xl,
    };
  }

  @override
  Widget build(BuildContext context) {
    final resolvedSize = _resolvedQrSize;
    final resolvedQuietZone = _resolvedQuietZone;
    final errorLevel = showCenterShieldBadge ? QrErrorCorrectLevel.H : QrErrorCorrectLevel.M;
    final resolvedSemanticLabel =
        semanticLabel ??
        (isExpired
            ? '${expiredCaption ?? context.strings.common.qrExpired} ($expiredLabel)'
            : context.strings.common.scannableQr);

    return Semantics(
      container: true,
      image: !isExpired,
      label: resolvedSemanticLabel,
      child: DecoratedBox(
        key: const ValueKey<String>('pos-qr-quiet-zone'),
        decoration: const BoxDecoration(color: PosColors.surface, borderRadius: Radii.cardRadius),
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
                  backgroundColor: PosColors.surface,
                  errorCorrectionLevel: errorLevel,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: PosColors.onSurface,
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: PosColors.onSurface,
                  ),
                ),
                if (showCenterShieldBadge && !isExpired)
                  DecoratedBox(
                    key: const ValueKey<String>('pos-qr-shield-badge'),
                    decoration: BoxDecoration(
                      color: PosColors.surface,
                      borderRadius: Radii.smRadius,
                      border: Border.all(color: PosColors.outlineVariant),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(Spacing.xs),
                      child: Icon(
                        LucideIcons.shield,
                        size: PosIconSize.lg,
                        color: PosColors.primary,
                      ),
                    ),
                  ),
                if (isExpired)
                  Positioned.fill(
                    child: DecoratedBox(
                      key: const ValueKey<String>('pos-qr-expired-overlay'),
                      decoration: BoxDecoration(
                        color: PosColors.surface.withValues(alpha: 0.92),
                        borderRadius: Radii.smRadius,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Text(
                            expiredLabel,
                            style: PosTypography.displayLgMobile.copyWith(
                              color: PosColors.error,
                              fontFeatures: PosTypography.tabularFeatures,
                            ),
                          ),
                          const SizedBox(height: Spacing.xs),
                          Text(
                            expiredCaption ?? context.strings.common.qrExpired,
                            textAlign: TextAlign.center,
                            style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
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
