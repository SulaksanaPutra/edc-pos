import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:pos/adapters/edc/hal_exceptions.dart';
import 'package:pos/core/utils/pan_masker.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/store_settings_port.dart';

class RemoteHttpEdcAdapter implements EdcDriverPort {
  RemoteHttpEdcAdapter({required Dio dio, required StoreSettingsPort storeSettings})
    : _dio = dio,
      _storeSettings = storeSettings;

  final Dio _dio;
  final StoreSettingsPort _storeSettings;
  CancelToken? _activeSaleToken;

  static const Map<String, EdcTerminalPhase> _phaseByName = <String, EdcTerminalPhase>{
    'IDLE': EdcTerminalPhase.idle,
    'WAITING_FOR_CARD': EdcTerminalPhase.waitingForCard,
    'READING_CHIP': EdcTerminalPhase.readingChip,
    'AUTHORIZING': EdcTerminalPhase.authorizing,
    'APPROVED': EdcTerminalPhase.approved,
    'DECLINED': EdcTerminalPhase.declined,
    'EARLY_CHIP_PULL': EdcTerminalPhase.earlyChipPull,
    'NFC_CLASH': EdcTerminalPhase.nfcClash,
    'DISCONNECTED': EdcTerminalPhase.disconnected,
  };

  @override
  Stream<EdcFrame> startSale({required String idempotencyKey, required Money amountMinor}) {
    final cancelToken = CancelToken();
    _activeSaleToken = cancelToken;
    final controller = StreamController<EdcFrame>();
    StreamSubscription<EdcFrame>? frames;
    controller
      ..onListen = () {
        frames = _readSale(idempotencyKey, amountMinor, cancelToken).listen(
          controller.add,
          onError: controller.addError,
          onDone: () => unawaited(controller.close()),
        );
      }
      ..onCancel = () {
        cancelToken.cancel('No longer listening');
        return frames?.cancel();
      };
    return controller.stream;
  }

  Stream<EdcFrame> _readSale(
    String idempotencyKey,
    Money amountMinor,
    CancelToken cancelToken,
  ) async* {
    try {
      final response = await _dio.post<ResponseBody>(
        '/__hal/edc/sales/stream',
        data: <String, Object?>{
          'idempotencyKey': idempotencyKey,
          'amountMinor': amountMinor.minor,
          'currency': amountMinor.currency.code,
        },
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.stream,
          receiveTimeout: const Duration(minutes: 5),
          headers: const <String, Object?>{'Accept': 'text/event-stream'},
        ),
      );
      final body = response.data;
      if (body == null) {
        yield const EdcFrame(
          phase: EdcTerminalPhase.disconnected,
          sanitizedMessage: 'Empty EDC stream response',
          errorCode: 'EDC_DISCONNECTED',
        );
        return;
      }

      final lineStream = body.stream
          .cast<List<int>>()
          .transform(utf8.decoder)
          .transform(const LineSplitter());

      await for (final line in lineStream) {
        if (!line.startsWith('data:')) {
          continue;
        }
        final rawPayload = line.substring(5).trim();
        if (rawPayload.isEmpty) {
          continue;
        }
        final frame = _decodeFrame(rawPayload);
        if (frame != null) {
          yield frame;
        }
      }
    } on DioException catch (error) {
      if (CancelToken.isCancel(error)) {
        return;
      }
      yield EdcFrame(
        phase: EdcTerminalPhase.disconnected,
        sanitizedMessage: PanMasker.sanitize(error.message ?? 'EDC simulator unreachable'),
        errorCode: 'EDC_DISCONNECTED',
      );
    } finally {
      if (identical(_activeSaleToken, cancelToken)) {
        _activeSaleToken = null;
      }
    }
  }

  @override
  Future<void> cancelActiveSale() async {
    try {
      await _dio.post<Object?>('/__hal/edc/sales/cancel');
    } on DioException catch (error) {
      throw HalException(
        code: HalErrorCode.disconnected,
        message: error.message ?? 'EDC terminal unreachable',
      );
    }
  }

  @override
  Future<EdcBatchTotals> queryBatchTotals() async {
    final response = await _dio.get<Map<String, Object?>>('/__hal/edc/batch-totals');
    final data = response.data ?? const <String, Object?>{};
    final currency = (await _storeSettings.requireMoneySettings()).currency;
    return EdcBatchTotals(
      batchId: data['batchId'] is String ? data['batchId']! as String : '',
      transactionCount: data['transactionCount'] is int ? data['transactionCount']! as int : 0,
      totalMinor: Money(data['totalMinor'] is int ? data['totalMinor']! as int : 0, currency),
    );
  }

  @override
  Future<bool> checkConnection() async {
    try {
      final response = await _dio.get<Map<String, Object?>>('/__hal/edc/health');
      final data = response.data;
      return response.statusCode == 200 && data != null && data['connected'] == true;
    } on DioException {
      return false;
    }
  }

  EdcFrame? _decodeFrame(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<Object?, Object?>) {
      return null;
    }
    final phaseName = decoded['phase'];
    if (phaseName is! String) {
      return null;
    }
    final phase = _phaseByName[phaseName];
    if (phase == null) {
      return null;
    }
    final rawMessage = decoded['message'];
    return EdcFrame(
      phase: phase,
      sanitizedMessage: PanMasker.sanitize(rawMessage is String ? rawMessage : phaseName),
      stan: decoded['stan'] is String ? decoded['stan']! as String : null,
      approvalCode: decoded['approvalCode'] is String ? decoded['approvalCode']! as String : null,
      maskedPan: decoded['maskedPan'] is String ? decoded['maskedPan']! as String : null,
      cardTokenHash: decoded['cardTokenHash'] is String
          ? decoded['cardTokenHash']! as String
          : null,
      errorCode: decoded['errorCode'] is String ? decoded['errorCode']! as String : null,
    );
  }

  @override
  Future<void> dispose() async {
    _activeSaleToken?.cancel('Disposed');
    _activeSaleToken = null;
  }
}
