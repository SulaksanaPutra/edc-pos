import 'package:aegistill_mpos/core/utils/pan_masker.dart';

enum HalErrorCode {
  disconnected,
  timeout,
  busy,
  permissionDenied,
  hardwareFault,
  invalidPayload,
  channelUnavailable,
  unknown,
}

class HalException implements Exception {
  HalException({required this.code, required String message, this.platformCode})
    : message = PanMasker.sanitize(message);

  final HalErrorCode code;
  final String message;
  final String? platformCode;

  static const Map<String, HalErrorCode> _codeByPlatform = <String, HalErrorCode>{
    'DISCONNECTED': HalErrorCode.disconnected,
    'TIMEOUT': HalErrorCode.timeout,
    'BUSY': HalErrorCode.busy,
    'PERMISSION_DENIED': HalErrorCode.permissionDenied,
    'HARDWARE_FAULT': HalErrorCode.hardwareFault,
    'INVALID_PAYLOAD': HalErrorCode.invalidPayload,
    'CHANNEL_UNAVAILABLE': HalErrorCode.channelUnavailable,
  };

  static HalErrorCode mapPlatformCode(String? rawCode) {
    if (rawCode == null) {
      return HalErrorCode.unknown;
    }
    return _codeByPlatform[rawCode.toUpperCase()] ?? HalErrorCode.unknown;
  }

  @override
  String toString() {
    final suffix = platformCode == null ? '' : ' ($platformCode)';
    return 'HalException[${code.name}]$suffix: $message';
  }
}
