import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_icon_button.dart';
import 'package:pos/core/ui/primitives/pos_pressable.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';

class SelfCheckoutWelcomeBar extends StatelessWidget {
  const SelfCheckoutWelcomeBar({
    required this.storeName,
    this.onRequestAssistance,
    this.onStaffLogin,
    this.onLanguageTap,
    super.key,
  });

  final String storeName;
  final VoidCallback? onRequestAssistance;
  final VoidCallback? onStaffLogin;
  final VoidCallback? onLanguageTap;

  @override
  Widget build(BuildContext context) {
    final resolvedStore = storeName.trim().isEmpty ? 'POS' : storeName.trim();
    return Container(
      key: const ValueKey<String>('self-checkout-welcome-bar'),
      padding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.sm),
      decoration: const BoxDecoration(
        color: PosColors.surfaceContainer,
        border: Border(bottom: BorderSide(color: PosColors.outlineVariant)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: PosPressable(
              key: const ValueKey<String>('self-checkout-staff-longpress'),
              onLongPress: onStaffLogin,
              enableScale: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    context.strings.register.welcomeTo(resolvedStore),
                    style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    context.posCopy.selfCheckoutWelcomeSubtitle,
                    style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: Spacing.sm),
          if (onLanguageTap != null) ...<Widget>[
            PosIconButton(
              key: const ValueKey<String>('change-language-button'),
              icon: LucideIcons.languages,
              color: PosColors.onSurfaceVariant,
              tooltip: context.strings.common.changeLanguage,
              onPressed: onLanguageTap,
            ),
            const SizedBox(width: Spacing.xs),
          ],
          if (onRequestAssistance != null)
            PosSecondaryButton(
              key: const ValueKey<String>('self-checkout-need-help-btn'),
              label: context.strings.register.needHelp,
              leadingIcon: LucideIcons.headset,
              onPressed: onRequestAssistance,
            ),
        ],
      ),
    );
  }
}
