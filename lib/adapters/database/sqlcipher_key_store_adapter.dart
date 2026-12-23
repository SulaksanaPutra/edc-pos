import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class KeyValueStorage {
  Future<String?> read({required String key});
  Future<void> write({required String key, required String value});
}

class FlutterSecureKeyValueStorage implements KeyValueStorage {
  const FlutterSecureKeyValueStorage({
    this.storage = const FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
      iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
    ),
  });

  final FlutterSecureStorage storage;

  @override
  Future<String?> read({required String key}) => storage.read(key: key);

  @override
  Future<void> write({required String key, required String value}) =>
      storage.write(key: key, value: value);
}

class SqlCipherKeyStore {
  SqlCipherKeyStore({KeyValueStorage? storage, this.storageKey = defaultStorageKey, Random? random})
    : _storage = storage ?? const FlutterSecureKeyValueStorage(),
      _random = random ?? Random.secure();

  static const String defaultStorageKey = 'aegistill_sqlcipher_master_key_v1';
  static const int keyByteLength = 32;
  static const int hexKeyLength = keyByteLength * 2;
  static final RegExp _hexKeyPattern = RegExp(r'^[0-9a-fA-F]{64}$');

  final KeyValueStorage _storage;
  final String storageKey;
  final Random _random;

  /// Returns the existing hardware-wrapped 256-bit hex key or generates and
  /// persists a new cryptographically secure random key.
  Future<String> getOrCreateHexKey() async {
    final existing = await _storage.read(key: storageKey);
    if (existing != null) {
      return validateHexKey(existing);
    }
    final generated = generateHexKey();
    await _storage.write(key: storageKey, value: generated);
    return generated;
  }

  String generateHexKey() {
    final buffer = StringBuffer();
    for (var i = 0; i < keyByteLength; i++) {
      final byte = _random.nextInt(256);
      buffer.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  static String validateHexKey(String candidate) {
    if (!_hexKeyPattern.hasMatch(candidate)) {
      throw const FormatException(
        'SQLCipher master key must be exactly 64 hexadecimal characters (256-bit).',
      );
    }
    return candidate.toLowerCase();
  }
}
