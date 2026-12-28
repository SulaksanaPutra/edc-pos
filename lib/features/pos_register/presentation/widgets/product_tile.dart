import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/count_badge.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/icon_badge.dart';
import 'package:pos/core/ui/primitives/surface_card.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/enums/catalog_category.dart';

class ProductTile extends StatelessWidget {
  const ProductTile({
    required this.item,
    required this.onTap,
    super.key,
    this.inventoryTrackingEnabled = false,
  });

  static const double minTileHeight = 132;

  final CatalogItem item;
  final ValueChanged<CatalogItem> onTap;
  final bool inventoryTrackingEnabled;

  IconData _iconForCategory(CatalogCategory category) {
    return switch (category) {
      CatalogCategory.bev => LucideIcons.coffee,
      CatalogCategory.pst => LucideIcons.croissant,
      CatalogCategory.mrc => LucideIcons.shoppingBag,
      CatalogCategory.custom => LucideIcons.filePenLine,
    };
  }

  IconBadgeTone _toneForCategory(CatalogCategory category) {
    return switch (category) {
      CatalogCategory.bev => IconBadgeTone.primarySoft,
      CatalogCategory.pst => IconBadgeTone.warningSoft,
      CatalogCategory.mrc => IconBadgeTone.successSoft,
      CatalogCategory.custom => IconBadgeTone.neutralSubtle,
    };
  }

  @override
  Widget build(BuildContext context) {
    final stock = item.stockCount;
    final showStockBadge = inventoryTrackingEnabled && stock != null;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: minTileHeight),
      child: SurfaceCard(
        padding: const EdgeInsets.all(Spacing.md),
        onTap: () => onTap(item),
        semanticLabel: 'Add ${item.name}, ${item.category.wireValue}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                IconBadge(
                  icon: _iconForCategory(item.category),
                  tone: _toneForCategory(item.category),
                  size: IconBadgeSize.sm,
                ),
                const SizedBox(width: Spacing.sm),
                Expanded(
                  child: Text(
                    item.category.wireValue,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PosTypography.labelSm.copyWith(color: PosColors.onSurfaceVariant),
                  ),
                ),
                if (showStockBadge)
                  CountBadge(
                    label: '$stock left',
                    tone: stock > 0 ? CountBadgeTone.neutral : CountBadgeTone.warning,
                  ),
              ],
            ),
            const SizedBox(height: Spacing.sm),
            Text(
              item.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: PosTypography.titleMd,
            ),
            const SizedBox(height: Spacing.xs),
            CurrencyText(
              amountMinor: item.unitPriceMinor,
              style: PosTypography.labelLg.copyWith(color: PosColors.primary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
