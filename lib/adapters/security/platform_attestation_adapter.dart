import 'package:aegistill_mpos/core/utils/pan_masker.dart';
import 'package:aegistill_mpos/ports/attestation_port.dart';
import 'package:flutter/services.dart';

class PlatformAttestationAdapter implements AttestationPort {
  PlatformAttestationAdapter({MethodChannel methodChannel = defaultMethodChannel})
    : _methodChannel = methodChannel;

  static const MethodChannel defaultMethodChannel = MethodChannel('com.aegistill.pos/attestation');

  final MethodChannel _methodChannel;

  @override
  Future<AttestationResult> verifyIntegrity() async {
    try {
      final raw = await _methodChannel.invokeMethod<Object?>('verifyIntegrity');
      if (raw is! Map<Object?, Object?>) {
        return const AttestationResult(
          isDeviceTrusted: false,
          isSimBound: false,
          serverEpochMs: 0,
          deviceClockDriftMs: 0,
          failureReason: 'INVALID_ATTESTATION_PAYLOAD',
        );
      }
      final isDeviceTrusted = raw['isDeviceTrusted'] == true;
      final isSimBound = raw['isSimBound'] == true;
      final serverEpochMs = raw['serverEpochMs'];
      final deviceClockDriftMs = raw['deviceClockDriftMs'];
      final reasonRaw = raw['failureReason'];

      return AttestationResult(
        isDeviceTrusted: isDeviceTrusted,
        isSimBound: isSimBound,
        serverEpochMs: serverEpochMs is int ? serverEpochMs : 0,
        deviceClockDriftMs: deviceClockDriftMs is int ? deviceClockDriftMs : 0,
        failureReason: reasonRaw is String && reasonRaw.isNotEmpty
            ? PanMasker.sanitize(reasonRaw)
            : null,
      );
    } on MissingPluginException catch (error) {
      return AttestationResult(
        isDeviceTrusted: false,
        isSimBound: false,
        serverEpochMs: 0,
        deviceClockDriftMs: 0,
        failureReason: PanMasker.sanitize(error.message ?? 'ATTESTATION_CHANNEL_UNAVAILABLE'),
      );
    } on PlatformException catch (error) {
      return AttestationResult(
        isDeviceTrusted: false,
        isSimBound: false,
        serverEpochMs: 0,
        deviceClockDriftMs: 0,
        failureReason: PanMasker.sanitize(error.message ?? error.code),
      );
    }
  }

  @override
  Future<bool> verifySupervisorOverrideQr(String signedToken) async {
    if (signedToken.trim().isEmpty) {
      return false;
    }
    try {
      final verified = await _methodChannel.invokeMethod<bool>(
        'verifySupervisorOverrideQr',
        <String, Object?>{'signedToken': signedToken},
      );
      return verified ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
