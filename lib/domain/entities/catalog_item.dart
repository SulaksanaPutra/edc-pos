import 'package:equatable/equatable.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/domain/value_objects/money.dart';

final class CatalogItem extends Equatable {
  const CatalogItem({
    required this.id,
    required this.sku,
    required this.name,
    required this.categoryId,
    required this.categoryName,
    required this.unitPriceMinor,
    this.thumbnailUrl,
    this.isActive = true,
  });

  factory CatalogItem.fromJson(Map<String, Object?> json, Currency currency) {
    return CatalogItem(
      id: _req<String>(json, 'id'),
      sku: _req<String>(json, 'sku'),
      name: _req<String>(json, 'name'),
      categoryId: _req<String>(json, 'categoryId'),
      categoryName: _req<String>(json, 'categoryName'),
      unitPriceMinor: Money(_req<int>(json, 'unitPriceMinor'), currency),
      thumbnailUrl: json['thumbnailUrl'] as String?,
      isActive: (json['isActive'] as bool?) ?? true,
    );
  }

  final String id;
  final String sku;
  final String name;
  final String categoryId;
  final String categoryName;
  final Money unitPriceMinor;
  final String? thumbnailUrl;
  final bool isActive;

  CatalogItem copyWith({
    String? id,
    String? sku,
    String? name,
    String? categoryId,
    String? categoryName,
    Money? unitPriceMinor,
    String? thumbnailUrl,
    bool clearThumbnailUrl = false,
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
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'sku': sku,
      'name': name,
      'categoryId': categoryId,
      'categoryName': categoryName,
      'unitPriceMinor': unitPriceMinor.minor,
      'thumbnailUrl': thumbnailUrl,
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
