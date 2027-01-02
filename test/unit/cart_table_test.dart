import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/gateway/bff_image_url_mapper.dart';
import 'package:pos/adapters/gateway/cart_table_bff_adapter.dart';
import 'package:pos/domain/entities/cart_table_scene.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/register/application/cart_table_layout.dart';
import 'package:pos/features/register/presentation/bloc/cart_table_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_table_event.dart';

import 'support/cart_table_fixtures.dart';
import 'support/stub_bff.dart';

const Size _cart = Size(448, 358);

void main() {
  final scene = mockSenjaScene();
  final skus = <String>[for (final item in scene.items) item.sku, 'CUSTOM'];

  List<CartTableLine> linesFor(Iterable<String> skus) => <CartTableLine>[
    for (final sku in skus) (id: 'line-$sku', sku: sku),
  ];

  test('mock data: every dish has a photo, and every table picture exists', () {
    final menu = mockSenjaMenu();
    final urls = <String>{
      scene.tableImageUrl,
      for (final item in scene.items) item.imageUrl,
      for (final dish in menu) dish.thumbnailUrl ?? 'missing photo for ${dish.name}',
    };
    for (final url in urls) {
      expect(senjaImageFile(url).existsSync(), isTrue, reason: url);
    }
    expect(scene.items.map((item) => item.sku), everyElement(isIn(menu.map((d) => d.sku))));
    expect(Directory('tools/mockoon/assets/senja').listSync(), hasLength(urls.length));
  });

  group('CartTableLayout', () {
    test('keeps every combination of one to six items on the marble and inside the cart', () {
      for (var mask = 1; mask < 1 << skus.length; mask++) {
        final chosen = <String>[
          for (var i = 0; i < skus.length; i++)
            if (mask & (1 << i) != 0) skus[i],
        ];
        if (chosen.length > CartTableLayout.maxItems) {
          continue;
        }
        final layout = CartTableLayout.arrange(
          scene: scene,
          lines: linesFor(chosen),
          viewport: _cart,
        )!;
        final scale = layout.table.width / scene.tableWidth;
        expect(layout.placements, hasLength(chosen.length));
        for (final placement in layout.placements) {
          final rect = placement.rect;
          expect(rect.top, greaterThanOrEqualTo(0), reason: '$chosen');
          expect(rect.left, greaterThan(layout.table.left), reason: '$chosen');
          expect(rect.right, lessThan(layout.table.right), reason: '$chosen');
          expect(rect.bottom, greaterThan(layout.table.top + scene.surfaceTop * scale));
          expect(rect.bottom, lessThan(layout.table.top + scene.surfaceBottom * scale));
        }
      }
    });

    test('shows a lone item bigger than the same item on a full table', () {
      double heightOf(List<String> skus) => CartTableLayout.arrange(
        scene: scene,
        lines: linesFor(skus),
        viewport: _cart,
      )!.placements.firstWhere((p) => p.lineId == 'line-CKT-NEG').rect.height;

      expect(
        heightOf(const <String>['CKT-NEG']),
        greaterThan(heightOf(skus.take(6).toList()) * 1.4),
      );
    });

    test('places only the first six lines and refuses a cart that is too small', () {
      CartTableLayout? arrange(Size viewport) =>
          CartTableLayout.arrange(scene: scene, lines: linesFor(skus), viewport: viewport);
      expect(arrange(_cart)?.placements, hasLength(6));
      expect(arrange(const Size(448, 120)), isNull);
    });
  });

  group('CartTableBffAdapter', () {
    test('reads the scene and turns image paths into full addresses', () async {
      final bff = StubBff((_) => (statusCode: 200, body: scene.toJson()));
      final result = await CartTableBffAdapter(dio: bff.dio, tenantId: 'senja').loadScene();

      final loaded = (result as Ok<CartTableScene>).value;
      expect(bff.requests.single.path, '/v1/tenants/senja/table-scene');
      expect(loaded.tableImageUrl, 'https://bff.test/v1/tenants/senja/images/table.png');
      expect(loaded.items.first.imageUrl, startsWith('https://bff.test/v1/'));
    });

    test('reports an error for a broken or unreachable answer', () async {
      for (final body in <Map<String, Object?>?>[
        null,
        const <String, Object?>{},
        <String, Object?>{
          ...scene.toJson(),
          'items': const <Object?>['x'],
        },
        <String, Object?>{
          ...scene.toJson(),
          'items': const <Object?>[
            <String, Object?>{'sku': 'A', 'imageUrl': '/a.png', 'width': 0, 'height': 5},
          ],
        },
      ]) {
        final bff = StubBff((_) => body == null ? null : (statusCode: 200, body: body));
        expect(
          await CartTableBffAdapter(dio: bff.dio, tenantId: 'senja').loadScene(),
          isA<Err<CartTableScene>>(),
        );
      }
    });
  });

  test('CartTableBloc tries again after a failure and stops once loaded', () async {
    final port = FakeCartTablePort(null);
    final bloc = CartTableBloc(tablePort: port);
    addTearDown(bloc.close);
    Future<void> load() async {
      bloc.add(const CartTableLoadRequested());
      await pumpEventQueue();
    }

    await load();
    expect(bloc.state.scene, isNull);
    port.scene = scene;
    await load();
    await load();
    expect(bloc.state.scene, scene);
    expect(port.loadCount, 2);
  });

  test('resolveBffImageUrl only changes paths', () {
    const base = 'http://host:3002/';
    expect(resolveBffImageUrl(base, '/v1/a.png'), 'http://host:3002/v1/a.png');
    expect(resolveBffImageUrl(base, 'https://cdn.test/a.png'), 'https://cdn.test/a.png');
    expect(resolveBffImageUrl(base, ' '), isNull);
    expect(resolveBffImageUrl(base, null), isNull);
  });
}
