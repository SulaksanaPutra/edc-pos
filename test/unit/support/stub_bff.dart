import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

typedef StubReply = ({int statusCode, Map<String, Object?> body});

final class StubBff implements HttpClientAdapter {
  StubBff(this.onRequest);

  StubReply? Function(RequestOptions options) onRequest;
  final List<RequestOptions> requests = <RequestOptions>[];

  Dio get dio => Dio(BaseOptions(baseUrl: 'https://bff.test'))..httpClientAdapter = this;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final reply = onRequest(options);
    if (reply == null) {
      throw DioException.connectionError(requestOptions: options, reason: 'offline');
    }
    return ResponseBody.fromString(
      jsonEncode(reply.body),
      reply.statusCode,
      headers: const <String, List<String>>{
        Headers.contentTypeHeader: <String>['application/json'],
      },
    );
  }
}
