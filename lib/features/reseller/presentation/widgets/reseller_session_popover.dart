import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_anchored_popover.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_menu_tile.dart';

class ResellerSessionPopover extends StatelessWidget {
  const ResellerSessionPopover({
    required this.anchorRect,
    required this.resellerName,
    required this.onOpenSales,
    required this.onSignOut,
    required this.onClose,
    super.key,
  });

  final Rect anchorRect;
  final String resellerName;
  final VoidCallback onOpenSales;
  final VoidCallback onSignOut;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return PosAnchoredPopover(
      anchorRect: anchorRect,
      title: strings.reseller.sessionTitle,
      onClose: onClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          PosInsetContainer(
            hasBorder: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  resellerName,
                  style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  strings.bootShift.roleReseller,
                  style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
          SizedBox(height: Spacing.sm),
          PosMenuTile(
            key: const ValueKey<String>('session-action-reseller-sales'),
            icon: LucideIcons.chartColumn,
            label: strings.reseller.mySales,
            onTap: onOpenSales,
          ),
          PosMenuTile(
            key: const ValueKey<String>('session-action-reseller-sign-out'),
            icon: LucideIcons.logOut,
            label: strings.reseller.signOut,
            onTap: onSignOut,
          ),
        ],
      ),
    );
  }
}
