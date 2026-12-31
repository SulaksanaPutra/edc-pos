import 'package:flutter/material.dart';
import 'package:pos/core/capabilities/context/catalog_card_context.dart';
import 'package:pos/core/capabilities/contracts/catalog_card_capability.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/pos_haptics.dart';
import 'package:pos/core/ui/primitives/pos_press_scale.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/features/register/capabilities/product_card_capability.dart';

class ProductTile extends StatelessWidget {
  const ProductTile({
    required this.item,
    required this.onTap,
    super.key,
    this.inCartQuantity = 0,
    this.card = const ProductCardCapability(),
  });

  static const double minTileHeight = 200;

  final CatalogItem item;
  final ValueChanged<CatalogItem> onTap;
  final int inCartQuantity;
  final CatalogCardCapability card;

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
            child: card.buildCard(
              context,
              CatalogCardContext(item: item, inCartQuantity: inCartQuantity),
            ),
          ),
        ),
      ),
    );
  }
}
