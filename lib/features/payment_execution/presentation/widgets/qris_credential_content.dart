import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_animated_icon.dart';
import 'package:pos/core/ui/primitives/pos_qr_canvas.dart';
import 'package:pos/features/payment_execution/presentation/widgets/virtual_account_details_card.dart';

class QrisCredentialContent extends StatelessWidget {
  const QrisCredentialContent({
    required this.isExpired,
    required this.isAuthorizing,
    required this.isVirtualAccount,
    required this.hasActiveCredential,
    required this.payload,
    required this.number,
    required this.bank,
    super.key,
  });

  final bool isExpired;
  final bool isAuthorizing;
  final bool isVirtualAccount;
  final bool hasActiveCredential;
  final String? payload;
  final String? number;
  final String bank;

  @override
  Widget build(BuildContext context) {
    if (isExpired) {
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
                  isVirtualAccount
                      ? context.strings.payment.vaExpired
                      : context.strings.common.qrExpired,
                  key: const ValueKey<String>('qris-expired-mask'),
                  style: PosTypography.titleMd.copyWith(color: PosColors.onWarningContainer),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: Spacing.xs),
                Text(
                  isVirtualAccount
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
                isVirtualAccount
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

    if (!hasActiveCredential) {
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
                isVirtualAccount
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

    final vaNumber = number;
    if (isVirtualAccount && vaNumber != null) {
      return VirtualAccountDetailsCard(bank: bank, vaNumber: vaNumber);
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
