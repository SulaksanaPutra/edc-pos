import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/domain/entities/cart_table_scene.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/ports/cart_table_port.dart';

import 'store_money_fixtures.dart';

const String _imagePath = '/v1/tenants/senja/images/';

final class FakeCartTablePort implements CartTablePort {
  FakeCartTablePort(this.scene);

  CartTableScene? scene;
  int loadCount = 0;

  @override
  Future<Result<CartTableScene>> loadScene() async {
    loadCount += 1;
    final value = scene;
    return value == null
        ? const Err<CartTableScene>(ResultError(message: 'offline'))
        : Ok<CartTableScene>(value);
  }
}

Object? _mockBody(String endpoint, String label) {
  final mock =
      jsonDecode(File('tools/mockoon/bff_mockoon.json').readAsStringSync()) as Map<String, Object?>;
  final route = (mock['routes']! as List<Object?>).cast<Map<String, Object?>>().firstWhere(
    (route) => route['endpoint'] == endpoint,
  );
  final response = (route['responses']! as List<Object?>).cast<Map<String, Object?>>().firstWhere(
    (response) => response['label'] == label,
  );
  return jsonDecode(response['body']! as String);
}

CartTableScene mockSenjaScene() => CartTableScene.fromJson(
  _mockBody('v1/tenants/senja/table-scene', 'Table Scene (senja)')! as Map<String, Object?>,
);

List<CatalogItem> mockSenjaMenu() => <CatalogItem>[
  for (final raw
      in (_mockBody('v1/catalog/items', 'Catalog Items (senja)')! as List<Object?>)
          .cast<Map<String, Object?>>())
    CatalogItem.fromJson(<String, Object?>{
      ...raw,
      'categoryId': raw['category_id'],
      'categoryName': raw['category_name'],
      'thumbnailUrl': raw['thumbnail_url'],
    }, idr),
];

File senjaImageFile(String url) =>
    File('tools/mockoon/assets/senja/${url.substring(_imagePath.length)}');

Future<void> cacheSenjaImages(WidgetTester tester, CartTableScene scene) async {
  final urls = <String>[
    scene.tableImageUrl,
    for (final item in scene.items) item.imageUrl,
    for (final dish in mockSenjaMenu()) ?dish.thumbnailUrl,
  ];
  for (final url in urls) {
    final image = await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(senjaImageFile(url).readAsBytesSync());
      return (await codec.getNextFrame()).image;
    });
    final key = await NetworkImage(url).obtainKey(ImageConfiguration.empty);
    PaintingBinding.instance.imageCache.putIfAbsent(
      key,
      () => OneFrameImageStreamCompleter(Future<ImageInfo>.value(ImageInfo(image: image!))),
    );
  }
  addTearDown(PaintingBinding.instance.imageCache.clear);
}
