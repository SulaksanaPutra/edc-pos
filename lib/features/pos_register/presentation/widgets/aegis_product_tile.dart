import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_count_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_icon_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/domain/enums/catalog_category.dart';
import 'package:flutter/material.dart';

/// Reusable POS register catalog product tile (`minHeight >= 132dp`) per
/// `docs/ui-contract.md` Section 2.2.
///
/// Omits stock badges while [inventoryTrackingEnabled] is `false`.
class AegisProductTile extends StatelessWidget {
  const AegisProductTile({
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
      CatalogCategory.bev => Icons.local_cafe_outlined,
      CatalogCategory.pst => Icons.bakery_dining_outlined,
      CatalogCategory.mrc => Icons.shopping_bag_outlined,
      CatalogCategory.custom => Icons.edit_note_outlined,
    };
  }

  AegisIconBadgeTone _toneForCategory(CatalogCategory category) {
    return switch (category) {
      CatalogCategory.bev => AegisIconBadgeTone.primarySoft,
      CatalogCategory.pst => AegisIconBadgeTone.warningSoft,
      CatalogCategory.mrc => AegisIconBadgeTone.successSoft,
      CatalogCategory.custom => AegisIconBadgeTone.neutralSubtle,
    };
  }

  @override
  Widget build(BuildContext context) {
    final stock = item.stockCount;
    final showStockBadge = inventoryTrackingEnabled && stock != null;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: minTileHeight),
      child: AegisSurfaceCard(
        padding: const EdgeInsets.all(AegisSpacing.md),
        onTap: () => onTap(item),
        semanticLabel: 'Add ${item.name}, ${item.category.wireValue}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AegisIconBadge(
                  icon: _iconForCategory(item.category),
                  tone: _toneForCategory(item.category),
                  size: AegisIconBadgeSize.sm,
                ),
                const SizedBox(width: AegisSpacing.sm),
                Expanded(
                  child: Text(
                    item.category.wireValue,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AegisTypography.labelSm.copyWith(color: AegisColors.onSurfaceVariant),
                  ),
                ),
                if (showStockBadge)
                  AegisCountBadge(
                    label: '$stock left',
                    tone: stock > 0 ? AegisCountBadgeTone.neutral : AegisCountBadgeTone.warning,
                  ),
              ],
            ),
            const SizedBox(height: AegisSpacing.sm),
            Text(
              item.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AegisTypography.titleMd,
            ),
            const SizedBox(height: AegisSpacing.xs),
            AegisCurrencyText(
              amountMinor: item.unitPriceMinor,
              style: AegisTypography.labelLg.copyWith(color: AegisColors.primary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
