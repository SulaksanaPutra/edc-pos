import 'package:equatable/equatable.dart';

final class CartTableItem extends Equatable {
  const CartTableItem({
    required this.sku,
    required this.imageUrl,
    required this.width,
    required this.height,
  });

  factory CartTableItem.fromJson(Map<String, Object?> json) {
    final item = CartTableItem(
      sku: _req<String>(json, 'sku').trim(),
      imageUrl: _req<String>(json, 'imageUrl').trim(),
      width: _req<int>(json, 'width'),
      height: _req<int>(json, 'height'),
    );
    if (item.sku.isEmpty || item.imageUrl.isEmpty || item.width <= 0 || item.height <= 0) {
      throw const FormatException('Invalid table item');
    }
    return item;
  }

  final String sku;
  final String imageUrl;
  final int width;
  final int height;

  Map<String, Object?> toJson() => <String, Object?>{
    'sku': sku,
    'imageUrl': imageUrl,
    'width': width,
    'height': height,
  };

  @override
  List<Object?> get props => <Object?>[sku, imageUrl, width, height];
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}
