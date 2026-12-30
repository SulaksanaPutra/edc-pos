import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_toast.dart';
import 'package:pos/core/ui/primitives/pos_icon_button.dart';

class VirtualAccountDetailsCard extends StatelessWidget {
  const VirtualAccountDetailsCard({required this.bank, required this.vaNumber, super.key});

  final String bank;
  final String vaNumber;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          '$bank Virtual Account',
          key: const ValueKey<String>('va-bank-label'),
          style: PosTypography.labelLg.copyWith(color: PosColors.onSurface),
        ),
        const SizedBox(height: Spacing.sm),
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
              tooltip: 'Copy VA Number',
              icon: LucideIcons.copy,
              iconSize: PosIconSize.md,
              color: PosColors.primary,
              onPressed: () {
                unawaited(Clipboard.setData(ClipboardData(text: vaNumber)));
                PosToast.show(context, message: 'Virtual Account number copied.');
              },
            ),
          ],
        ),
        const SizedBox(height: Spacing.xs),
        Text(
          'Transfer the exact amount via mobile banking or ATM before the timer expires.',
          style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
        ),
      ],
    );
  }
}
