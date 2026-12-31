import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/pos_palette.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/pos_haptics.dart';
import 'package:pos/core/ui/primitives/pos_count_badge.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_press_scale.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/domain/entities/catalog_item.dart';

class ProductTile extends StatelessWidget {
  const ProductTile({required this.item, required this.onTap, super.key, this.inCartQuantity = 0});

  static const double minTileHeight = 200;

  final CatalogItem item;
  final ValueChanged<CatalogItem> onTap;
  final int inCartQuantity;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: minTileHeight),
      child: PosPressScale(
        child: PosSurfaceCard(
          padding: EdgeInsets.zero,
          onTap: () {
            PosHaptics.tap();
            onTap(item);
          },
          semanticLabel: item.categoryName.isNotEmpty
              ? context.strings.register.addItemIn(item.name, item.categoryName)
              : context.strings.register.addItem(item.name),
          child: ClipRRect(
            borderRadius: Radii.cardRadius,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      _ProductThumbnail(url: item.thumbnailUrl),
                      if (inCartQuantity > 0)
                        Positioned(
                          top: Spacing.xs,
                          left: Spacing.xs,
                          child: PosCountBadge(
                            key: ValueKey<String>('product-in-cart-badge-${item.sku}'),
                            label: '×$inCartQuantity',
                            tone: CountBadgeTone.primarySolid,
                            semanticLabel: context.strings.register.inCart(inCartQuantity),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(Spacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (item.categoryName.isNotEmpty) ...<Widget>[
                        Text(
                          item.categoryName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PosTypography.labelSm.copyWith(color: PosColors.onSurfaceVariant),
                        ),
                        const SizedBox(height: Spacing.xxs),
                      ],
                      Text(
                        item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                      ),
                      const SizedBox(height: Spacing.xs),
                      PosCurrencyText(
                        amountMinor: item.unitPriceMinor.minor,
                        style: PosTypography.titleMd.copyWith(color: context.posColors.primary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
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

class _ProductThumbnail extends StatelessWidget {
  const _ProductThumbnail({this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final trimmed = url?.trim();
    final hasUrl = trimmed != null && trimmed.isNotEmpty;

    if (!hasUrl) {
      return const _DefaultThumbnail();
    }

    return Image.network(
      trimmed,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => const _DefaultThumbnail(),
      loadingBuilder: (context, child, progress) {
        if (progress == null) {
          return child;
        }
        return const _DefaultThumbnail();
      },
    );
  }
}

class _DefaultThumbnail extends StatelessWidget {
  const _DefaultThumbnail();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: PosColors.surfaceSubtle,
      child: Center(
        child: Icon(LucideIcons.image, size: PosIconSize.xl, color: PosColors.onSurfaceVariant),
      ),
    );
  }
}
