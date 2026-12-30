import 'package:equatable/equatable.dart';

sealed class CatalogEvent extends Equatable {
  const CatalogEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class CatalogLoadRequested extends CatalogEvent {
  const CatalogLoadRequested();
}

final class CatalogCategorySelected extends CatalogEvent {
  const CatalogCategorySelected(this.categoryId);

  final String? categoryId;

  @override
  List<Object?> get props => <Object?>[categoryId];
}

final class CatalogSearchChanged extends CatalogEvent {
  const CatalogSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => <Object?>[query];
}

final class CatalogBarcodeScanned extends CatalogEvent {
  const CatalogBarcodeScanned(this.sku);

  final String sku;

  @override
  List<Object?> get props => <Object?>[sku];
}
