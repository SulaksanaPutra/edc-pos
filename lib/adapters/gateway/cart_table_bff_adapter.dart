import 'package:dio/dio.dart';
import 'package:pos/adapters/gateway/bff_image_url_mapper.dart';
import 'package:pos/domain/entities/cart_table_scene.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/ports/cart_table_port.dart';

final class CartTableBffAdapter implements CartTablePort {
  const CartTableBffAdapter({required Dio dio, required String tenantId})
    : _dio = dio,
      _tenantId = tenantId;

  static const ResultError _unavailable = ResultError(
    message: 'The table view is not available right now.',
    retryable: true,
  );

  final Dio _dio;
  final String _tenantId;

  @override
  Future<Result<CartTableScene>> loadScene() async {
    try {
      final response = await _dio.get<Object?>('/v1/tenants/$_tenantId/table-scene');
      final data = response.data;
      if (data is! Map<String, Object?>) {
        throw const FormatException('Expected a table scene');
      }
      return Ok<CartTableScene>(CartTableScene.fromJson(_withFullImageUrls(data)));
    } on DioException {
      return const Err<CartTableScene>(_unavailable);
    } on FormatException {
      return const Err<CartTableScene>(_unavailable);
    }
  }

  Map<String, Object?> _withFullImageUrls(Map<String, Object?> data) {
    final items = data['items'];
    return <String, Object?>{
      'table': _resolveImage(data['table']),
      'items': items is List<Object?> ? items.map(_resolveImage).toList(growable: false) : items,
    };
  }

  Object? _resolveImage(Object? entry) {
    if (entry is! Map<String, Object?>) {
      return entry;
    }
    final url = entry['imageUrl'];
    return <String, Object?>{
      ...entry,
      'imageUrl': url is String ? resolveBffImageUrl(_dio.options.baseUrl, url) : url,
    };
  }
}
