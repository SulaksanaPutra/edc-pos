import 'package:flutter/services.dart';
import 'package:pos/ports/connectivity_port.dart';

class PlatformConnectivityAdapter implements ConnectivityPort {
  PlatformConnectivityAdapter({
    MethodChannel methodChannel = defaultMethodChannel,
    EventChannel eventChannel = defaultEventChannel,
  }) : _methodChannel = methodChannel,
       _eventChannel = eventChannel;

  static const MethodChannel defaultMethodChannel = MethodChannel('com.pos/connectivity');

  static const EventChannel defaultEventChannel = EventChannel('com.pos/connectivity_events');

  static const Map<String, ConnectivityState> _stateByName = <String, ConnectivityState>{
    'ONLINE': ConnectivityState.online,
    'CONNECTED': ConnectivityState.online,
    'OFFLINE': ConnectivityState.offline,
    'DISCONNECTED': ConnectivityState.offline,
    'NONE': ConnectivityState.offline,
  };

  final MethodChannel _methodChannel;
  final EventChannel _eventChannel;

  @override
  Stream<ConnectivityState> get statusStream {
    return _eventChannel.receiveBroadcastStream().map(decodeStatus);
  }

  @override
  Future<ConnectivityState> currentStatus() async {
    try {
      final raw = await _methodChannel.invokeMethod<Object?>('currentStatus');
      return decodeStatus(raw);
    } on MissingPluginException {
      return ConnectivityState.offline;
    } on PlatformException {
      return ConnectivityState.offline;
    }
  }

  static ConnectivityState decodeStatus(Object? raw) {
    if (raw is bool) {
      return raw ? ConnectivityState.online : ConnectivityState.offline;
    }
    if (raw is String) {
      return _stateByName[raw.toUpperCase()] ?? ConnectivityState.offline;
    }
    if (raw is Map<Object?, Object?>) {
      final status = raw['status'];
      if (status is String) {
        return _stateByName[status.toUpperCase()] ?? ConnectivityState.offline;
      }
      final isOnline = raw['isOnline'];
      if (isOnline is bool) {
        return isOnline ? ConnectivityState.online : ConnectivityState.offline;
      }
    }
    return ConnectivityState.offline;
  }

  @override
  Future<void> dispose() async {}
}
