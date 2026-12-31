import 'dart:async';

import 'package:flutter/services.dart';
import 'package:pos/adapters/edc/hal_exceptions.dart';
import 'package:pos/core/utils/pan_masker.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/store_settings_port.dart';

class PlatformChannelEdcAdapter implements EdcDriverPort {
  PlatformChannelEdcAdapter({
    required StoreSettingsPort storeSettings,
    MethodChannel methodChannel = defaultMethodChannel,
    EventChannel telemetryChannel = defaultTelemetryChannel,
  }) : _storeSettings = storeSettings,
       _methodChannel = methodChannel,
       _telemetryChannel = telemetryChannel;

  final StoreSettingsPort _storeSettings;

  static const MethodChannel defaultMethodChannel = MethodChannel('com.pos/edc_hardware');

  static const EventChannel defaultTelemetryChannel = EventChannel('com.pos/edc_telemetry');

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

  static const Set<EdcTerminalPhase> _terminalPhases = <EdcTerminalPhase>{
    EdcTerminalPhase.approved,
    EdcTerminalPhase.declined,
    EdcTerminalPhase.earlyChipPull,
    EdcTerminalPhase.nfcClash,
    EdcTerminalPhase.disconnected,
  };

  final MethodChannel _methodChannel;
  final EventChannel _telemetryChannel;

  @override
  Stream<EdcFrame> startSale({required String idempotencyKey, required Money amountMinor}) {
    if (idempotencyKey.trim().isEmpty) {
      return Stream<EdcFrame>.error(
        HalException(
          code: HalErrorCode.invalidPayload,
          message: 'idempotencyKey must not be empty',
        ),
      );
    }
    if (!amountMinor.isPositive) {
      return Stream<EdcFrame>.error(
        HalException(
          code: HalErrorCode.invalidPayload,
          message: 'amountMinor must be strictly positive',
        ),
      );
    }

    final controller = StreamController<EdcFrame>();
    StreamSubscription<Object?>? telemetrySub;
    var closed = false;

    Future<void> closeSafely() async {
      if (closed) {
        return;
      }
      closed = true;
      await telemetrySub?.cancel();
      await controller.close();
    }

    controller
      ..onListen = () {
        telemetrySub = _telemetryChannel
            .receiveBroadcastStream(<String, Object?>{'idempotencyKey': idempotencyKey})
            .listen(
              (Object? event) {
                if (closed) {
                  return;
                }
                final frame = decodeFrame(event);
                if (frame == null) {
                  return;
                }
                controller.add(frame);
                if (_terminalPhases.contains(frame.phase)) {
                  unawaited(closeSafely());
                }
              },
              onError: (Object error) {
                if (closed) {
                  return;
                }
                controller.addError(_mapError(error));
                unawaited(closeSafely());
              },
              onDone: () {
                unawaited(closeSafely());
              },
            );

        unawaited(
          _invokeStartSale(
            idempotencyKey: idempotencyKey,
            amountMinor: amountMinor,
            controller: controller,
            closeSafely: closeSafely,
          ),
        );
      }
      ..onCancel = closeSafely;
    return controller.stream;
  }

  Future<void> _invokeStartSale({
    required String idempotencyKey,
    required Money amountMinor,
    required StreamController<EdcFrame> controller,
    required Future<void> Function() closeSafely,
  }) async {
    try {
      final response = await _methodChannel
          .invokeMethod<Object?>('startEmvPayment', <String, Object?>{
            'idempotencyKey': idempotencyKey,
            'amountMinor': amountMinor.minor,
            'currency': amountMinor.currency.code,
          });
      if (controller.isClosed) {
        return;
      }
      final frame = decodeFrame(response);
      if (frame != null) {
        controller.add(frame);
        if (_terminalPhases.contains(frame.phase)) {
          await closeSafely();
        }
      }
    } on Object catch (error) {
      if (controller.isClosed) {
        return;
      }
      controller.addError(_mapError(error));
      await closeSafely();
    }
  }

  @override
  Future<void> cancelActiveSale() async {
    try {
      await _methodChannel.invokeMethod<void>('abortPayment');
    } on Object catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<EdcBatchTotals> queryBatchTotals() async {
    try {
      final raw = await _methodChannel.invokeMethod<Object?>('queryBatchTotals');
      if (raw is! Map<Object?, Object?>) {
        throw HalException(
          code: HalErrorCode.invalidPayload,
          message: 'EDC batch totals payload must be a map',
        );
      }
      final batchId = raw['batchId'];
      final transactionCount = raw['transactionCount'];
      final totalMinor = raw['totalMinor'];
      if (batchId is! String || transactionCount is! int || totalMinor is! int) {
        throw HalException(
          code: HalErrorCode.invalidPayload,
          message: 'EDC batch totals payload missing required typed fields',
        );
      }
      final currency = (await _storeSettings.requireMoneySettings()).currency;
      return EdcBatchTotals(
        batchId: batchId,
        transactionCount: transactionCount,
        totalMinor: Money(totalMinor, currency),
      );
    } on HalException {
      rethrow;
    } on Object catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<bool> checkConnection() async {
    try {
      final connected = await _methodChannel.invokeMethod<bool>('checkConnection');
      return connected ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static EdcFrame? decodeFrame(Object? payload) {
    if (payload is! Map<Object?, Object?>) {
      return null;
    }
    final phaseRaw = payload['phase'] ?? payload['state'];
    if (phaseRaw is! String) {
      return null;
    }
    final phase = _phaseByName[phaseRaw.toUpperCase()] ?? EdcTerminalPhase.disconnected;
    final messageRaw = payload['message'] ?? payload['sanitizedMessage'];
    final message = messageRaw is String ? PanMasker.sanitize(messageRaw) : phase.name;
    final stan = payload['stan'];
    final approvalCode = payload['approvalCode'] ?? payload['authCode'];
    final panRaw = payload['maskedPan'];
    final maskedPan = panRaw is String && panRaw.isNotEmpty ? PanMasker.mask(panRaw) : null;
    final cardTokenHash = payload['cardTokenHash'];
    final errorCode = payload['errorCode'];

    return EdcFrame(
      phase: phase,
      sanitizedMessage: message,
      stan: stan is String ? stan : null,
      approvalCode: approvalCode is String ? approvalCode : null,
      maskedPan: maskedPan,
      cardTokenHash: cardTokenHash is String ? cardTokenHash : null,
      errorCode: errorCode is String ? errorCode : null,
    );
  }

  HalException _mapError(Object error) {
    if (error is HalException) {
      return error;
    }
    if (error is MissingPluginException) {
      return HalException(
        code: HalErrorCode.channelUnavailable,
        message: error.message ?? 'EDC platform channel unavailable',
      );
    }
    if (error is PlatformException) {
      return HalException(
        code: HalException.mapPlatformCode(error.code),
        platformCode: error.code,
        message: error.message ?? 'EDC platform communication failure',
      );
    }
    return HalException(code: HalErrorCode.unknown, message: error.toString());
  }

  @override
  Future<void> dispose() async {}
}
