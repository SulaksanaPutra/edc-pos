import 'package:pos/domain/entities/catalog_item.dart';

final class CatalogCardContext {
  const CatalogCardContext({required this.item, required this.inCartQuantity});

  final CatalogItem item;
  final int inCartQuantity;
}
