import 'package:equatable/equatable.dart';

class CatalogItem extends Equatable {
  const CatalogItem({
    required this.id,
    required this.sku,
    required this.name,
    required this.categoryId,
    required this.categoryName,
    required this.unitPriceMinor,
    this.thumbnailUrl,
    this.stockCount,
    this.isActive = true,
  });

  factory CatalogItem.fromJson(Map<String, Object?> json) {
    return CatalogItem(
      id: _req<String>(json, 'id'),
      sku: _req<String>(json, 'sku'),
      name: _req<String>(json, 'name'),
      categoryId: _req<String>(json, 'category_id'),
      categoryName: _req<String>(json, 'category_name'),
      unitPriceMinor: _req<int>(json, 'unitPriceMinor'),
      thumbnailUrl: json['thumbnail_url'] as String?,
      stockCount: json['stockCount'] as int?,
      isActive: (json['isActive'] as bool?) ?? true,
    );
  }

  final String id;
  final String sku;
  final String name;
  final String categoryId;
  final String categoryName;
  final int unitPriceMinor;
  final String? thumbnailUrl;
  final int? stockCount;
  final bool isActive;

  CatalogItem copyWith({
    String? id,
    String? sku,
    String? name,
    String? categoryId,
    String? categoryName,
    int? unitPriceMinor,
    String? thumbnailUrl,
    bool clearThumbnailUrl = false,
    int? stockCount,
    bool? isActive,
  }) {
    return CatalogItem(
      id: id ?? this.id,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      unitPriceMinor: unitPriceMinor ?? this.unitPriceMinor,
      thumbnailUrl: clearThumbnailUrl ? null : (thumbnailUrl ?? this.thumbnailUrl),
      stockCount: stockCount ?? this.stockCount,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'sku': sku,
      'name': name,
      'category_id': categoryId,
      'category_name': categoryName,
      'unitPriceMinor': unitPriceMinor,
      'thumbnail_url': thumbnailUrl,
      'stockCount': stockCount,
      'isActive': isActive,
    };
  }

  @override
  List<Object?> get props {
    return <Object?>[
      id,
      sku,
      name,
      categoryId,
      categoryName,
      unitPriceMinor,
      thumbnailUrl,
      stockCount,
      isActive,
    ];
  }
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}
