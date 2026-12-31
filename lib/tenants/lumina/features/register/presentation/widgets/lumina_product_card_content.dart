import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/capabilities/context/catalog_card_context.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_count_badge.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_icon_badge.dart';
import 'package:pos/features/register/presentation/widgets/product_thumbnail.dart';

class LuminaProductCardContent extends StatelessWidget {
  const LuminaProductCardContent({required this.cardContext, super.key});

  final CatalogCardContext cardContext;

  @override
  Widget build(BuildContext context) {
    final item = cardContext.item;
    final inCartQuantity = cardContext.inCartQuantity;

    return Padding(
      padding: EdgeInsets.all(Spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
          SizedBox(height: Spacing.sm),
          Expanded(
            child: ClipRRect(
              borderRadius: Radii.controlRadius,
              child: ProductThumbnail(
                url: item.thumbnailUrl,
                placeholder: const _TreatmentPlaceholder(),
              ),
            ),
          ),
          SizedBox(height: Spacing.sm),
          Row(
            children: <Widget>[
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: PosCurrencyText(
                    amountMinor: item.unitPriceMinor.minor,
                    style: PosTypography.titleMd.copyWith(color: PosColors.primary),
                    maxLines: 1,
                  ),
                ),
              ),
              SizedBox(width: Spacing.sm),
              SizedBox(
                height: 36,
                child: Center(
                  widthFactor: 1,
                  child: inCartQuantity > 0
                      ? PosCountBadge(
                          key: ValueKey<String>('product-in-cart-badge-${item.sku}'),
                          label: '×$inCartQuantity',
                          tone: CountBadgeTone.primarySolid,
                          semanticLabel: context.strings.register.inCart(inCartQuantity),
                        )
                      : const PosIconBadge(
                          icon: LucideIcons.plus,
                          size: IconBadgeSize.sm,
                          shape: IconBadgeShape.circle,
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TreatmentPlaceholder extends StatelessWidget {
  const _TreatmentPlaceholder();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: PosColors.primaryContainer,
      child: Center(
        child: Icon(
          LucideIcons.sparkles,
          size: PosIconSize.xl,
          color: PosColors.onPrimaryContainer,
        ),
      ),
    );
  }
}
