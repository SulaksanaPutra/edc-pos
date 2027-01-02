import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/cart_table_item.dart';

final class CartTableScene extends Equatable {
  const CartTableScene({
    required this.tableImageUrl,
    required this.tableWidth,
    required this.tableHeight,
    required this.surfaceTop,
    required this.surfaceBottom,
    required this.items,
  });

  factory CartTableScene.fromJson(Map<String, Object?> json) {
    final table = _req<Map<String, Object?>>(json, 'table');
    final scene = CartTableScene(
      tableImageUrl: _req<String>(table, 'imageUrl').trim(),
      tableWidth: _req<int>(table, 'width'),
      tableHeight: _req<int>(table, 'height'),
      surfaceTop: _req<int>(table, 'surfaceTop'),
      surfaceBottom: _req<int>(table, 'surfaceBottom'),
      items: <CartTableItem>[
        for (final entry in _req<List<Object?>>(json, 'items'))
          if (entry is Map<String, Object?>)
            CartTableItem.fromJson(entry)
          else
            throw const FormatException('Invalid table item'),
      ],
    );
    if (scene.tableImageUrl.isEmpty ||
        scene.tableWidth <= 0 ||
        scene.surfaceTop < 0 ||
        scene.surfaceBottom <= scene.surfaceTop ||
        scene.tableHeight < scene.surfaceBottom) {
      throw const FormatException('Invalid table');
    }
    return scene;
  }

  final String tableImageUrl;
  final int tableWidth;
  final int tableHeight;
  final int surfaceTop;
  final int surfaceBottom;
  final List<CartTableItem> items;

  CartTableItem? itemFor(String sku) {
    for (final item in items) {
      if (item.sku == sku) {
        return item;
      }
    }
    return null;
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'table': <String, Object?>{
      'imageUrl': tableImageUrl,
      'width': tableWidth,
      'height': tableHeight,
      'surfaceTop': surfaceTop,
      'surfaceBottom': surfaceBottom,
    },
    'items': <Map<String, Object?>>[for (final item in items) item.toJson()],
  };

  @override
  List<Object?> get props => <Object?>[
    tableImageUrl,
    tableWidth,
    tableHeight,
    surfaceTop,
    surfaceBottom,
    items,
  ];
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}
