import 'package:flutter/services.dart';
import 'package:pos/adapters/database/sqlcipher_key_store_adapter.dart';
import 'package:pos/domain/enums/app_language.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/ports/language_preference_port.dart';

class SecureLanguagePreferenceAdapter implements LanguagePreferencePort {
  const SecureLanguagePreferenceAdapter({
    KeyValueStorage storage = const FlutterSecureKeyValueStorage(),
  }) : _storage = storage;

  static const String storageKey = 'pos_terminal_language_v1';

  final KeyValueStorage _storage;

  @override
  Future<Result<AppLanguage>> readLanguage() async {
    try {
      return Ok<AppLanguage>(AppLanguage.fromWireValue(await _storage.read(key: storageKey)));
    } on PlatformException catch (error) {
      return Err<AppLanguage>(ResultError(message: error.code, code: 'LANGUAGE_READ_FAILED'));
    } on MissingPluginException {
      return const Err<AppLanguage>(
        ResultError(message: 'storage unavailable', code: 'LANGUAGE_READ_FAILED'),
      );
    }
  }

  @override
  Future<Result<AppLanguage>> saveLanguage(AppLanguage language) async {
    try {
      await _storage.write(key: storageKey, value: language.wireValue);
      return Ok<AppLanguage>(language);
    } on PlatformException catch (error) {
      return Err<AppLanguage>(ResultError(message: error.code, code: 'LANGUAGE_SAVE_FAILED'));
    } on MissingPluginException {
      return const Err<AppLanguage>(
        ResultError(message: 'storage unavailable', code: 'LANGUAGE_SAVE_FAILED'),
      );
    }
  }
}
