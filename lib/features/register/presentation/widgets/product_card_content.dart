import 'package:flutter/material.dart';
import 'package:pos/core/capabilities/context/catalog_card_context.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_count_badge.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/features/register/presentation/widgets/product_thumbnail.dart';

class ProductCardContent extends StatelessWidget {
  const ProductCardContent({required this.cardContext, super.key});

  final CatalogCardContext cardContext;

  @override
  Widget build(BuildContext context) {
    final item = cardContext.item;
    final inCartQuantity = cardContext.inCartQuantity;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              ProductThumbnail(url: item.thumbnailUrl),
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
          padding: EdgeInsets.all(Spacing.md),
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
                SizedBox(height: Spacing.xxs),
              ],
              Text(
                item.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
              ),
              SizedBox(height: Spacing.xs),
              PosCurrencyText(
                amountMinor: item.unitPriceMinor.minor,
                style: PosTypography.titleMd.copyWith(color: PosColors.primary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
