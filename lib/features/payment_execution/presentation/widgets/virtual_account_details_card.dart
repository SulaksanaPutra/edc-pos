import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_toast.dart';
import 'package:pos/core/ui/primitives/pos_icon_button.dart';

class VirtualAccountDetailsCard extends StatelessWidget {
  const VirtualAccountDetailsCard({required this.bank, required this.vaNumber, super.key});

  final String? bank;
  final String vaNumber;

  @override
  Widget build(BuildContext context) {
    final bankName = bank;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          bankName == null || bankName.isEmpty
              ? context.strings.common.virtualAccount
              : context.strings.payment.vaTitle(bankName),
          key: const ValueKey<String>('va-bank-label'),
          style: PosTypography.labelLg.copyWith(color: PosColors.onSurface),
        ),
        SizedBox(height: Spacing.sm),
        Row(
          children: <Widget>[
            Expanded(
              child: SelectableText(
                vaNumber,
                key: const ValueKey<String>('va-number-text'),
                style: PosTypography.headlineMd.copyWith(
                  color: PosColors.onSurface,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ),
            PosIconButton(
              key: const ValueKey<String>('va-copy-btn'),
              tooltip: context.strings.payment.copyVa,
              icon: LucideIcons.copy,
              iconSize: PosIconSize.md,
              color: PosColors.primary,
              onPressed: () {
                unawaited(Clipboard.setData(ClipboardData(text: vaNumber)));
                PosToast.show(context, message: context.strings.payment.vaCopied);
              },
            ),
          ],
        ),
        SizedBox(height: Spacing.xs),
        Text(
          context.strings.payment.vaInstructions,
          style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
        ),
      ],
    );
  }
}
