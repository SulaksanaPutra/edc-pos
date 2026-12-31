import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/sqlcipher_key_store_adapter.dart';
import 'package:pos/adapters/security/secure_language_preference_adapter.dart';
import 'package:pos/core/utils/language_session.dart';
import 'package:pos/domain/enums/app_language.dart';

class _MemoryStorage implements KeyValueStorage {
  _MemoryStorage([String? saved]) {
    if (saved != null) {
      values[SecureLanguagePreferenceAdapter.storageKey] = saved;
    }
  }

  final Map<String, String> values = <String, String>{};
  bool failsToRead = false;
  bool failsToWrite = false;

  @override
  Future<String?> read({required String key}) async {
    if (failsToRead) {
      throw PlatformException(code: 'unreadable');
    }
    return values[key];
  }

  @override
  Future<void> write({required String key, required String value}) async {
    if (failsToWrite) {
      throw PlatformException(code: 'full');
    }
    values[key] = value;
  }
}

LanguageSession _sessionWith(_MemoryStorage storage) =>
    LanguageSession(preferences: SecureLanguagePreferenceAdapter(storage: storage));

void main() {
  group('starting language', () {
    test('is English when nothing was saved', () async {
      final session = _sessionWith(_MemoryStorage());
      await session.load();
      expect(session.language, AppLanguage.english);
    });

    test('is English when the saved choice is unknown', () async {
      final session = _sessionWith(_MemoryStorage('fr'));
      await session.load();
      expect(session.language, AppLanguage.english);
    });

    test('is English when the saved choice cannot be read', () async {
      final session = _sessionWith(_MemoryStorage('id')..failsToRead = true);
      await session.load();
      expect(session.language, AppLanguage.english);
    });

    test('is the saved choice when there is one', () async {
      final session = _sessionWith(_MemoryStorage('id'));
      await session.load();
      expect(session.language, AppLanguage.indonesian);
    });
  });

  test('a staff choice survives a restart', () async {
    final storage = _MemoryStorage();
    expect(await _sessionWith(storage).selectForTerminal(AppLanguage.indonesian), isTrue);

    final restarted = _sessionWith(storage);
    await restarted.load();
    expect(restarted.language, AppLanguage.indonesian);
  });

  test('a failed save still switches the language and reports the failure', () async {
    final session = _sessionWith(_MemoryStorage()..failsToWrite = true);
    expect(await session.selectForTerminal(AppLanguage.indonesian), isFalse);
    expect(session.language, AppLanguage.indonesian);
  });

  test('a guest choice is not saved and ends with the session', () async {
    final storage = _MemoryStorage();
    final session = _sessionWith(storage);
    var notifications = 0;
    session
      ..addListener(() => notifications++)
      ..selectForGuest(AppLanguage.indonesian);
    expect(session.language, AppLanguage.indonesian);
    expect(session.terminalLanguage, AppLanguage.english);
    expect(storage.values, isEmpty);

    session.endGuestSession();
    expect(session.language, AppLanguage.english);
    expect(notifications, 2);
  });

  test('a guest session returns to Indonesian when staff set the terminal to it', () async {
    final session = _sessionWith(_MemoryStorage('id'));
    await session.load();
    session
      ..selectForGuest(AppLanguage.english)
      ..endGuestSession();
    expect(session.language, AppLanguage.indonesian);
  });
}
