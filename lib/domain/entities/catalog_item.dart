import 'package:aegistill_mpos/domain/enums/catalog_category.dart';
import 'package:equatable/equatable.dart';

class CatalogItem extends Equatable {
  const CatalogItem({
    required this.id,
    required this.sku,
    required this.name,
    required this.category,
    required this.unitPriceMinor,
    this.stockCount,
    this.isActive = true,
  });

  factory CatalogItem.fromJson(Map<String, Object?> json) {
    return CatalogItem(
      id: _req<String>(json, 'id'),
      sku: _req<String>(json, 'sku'),
      name: _req<String>(json, 'name'),
      category: CatalogCategory.fromWireValue(_req<String>(json, 'category')),
      unitPriceMinor: _req<int>(json, 'unitPriceMinor'),
      stockCount: json['stockCount'] as int?,
      isActive: (json['isActive'] as bool?) ?? true,
    );
  }

  final String id;
  final String sku;
  final String name;
  final CatalogCategory category;
  final int unitPriceMinor;
  final int? stockCount;
  final bool isActive;

  CatalogItem copyWith({
    String? id,
    String? sku,
    String? name,
    CatalogCategory? category,
    int? unitPriceMinor,
    int? stockCount,
    bool? isActive,
  }) {
    return CatalogItem(
      id: id ?? this.id,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      category: category ?? this.category,
      unitPriceMinor: unitPriceMinor ?? this.unitPriceMinor,
      stockCount: stockCount ?? this.stockCount,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'sku': sku,
      'name': name,
      'category': category.wireValue,
      'unitPriceMinor': unitPriceMinor,
      'stockCount': stockCount,
      'isActive': isActive,
    };
  }

  @override
  List<Object?> get props {
    return <Object?>[id, sku, name, category, unitPriceMinor, stockCount, isActive];
  }
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}
