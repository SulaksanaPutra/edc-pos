import 'package:flutter/foundation.dart';
import 'package:pos/domain/enums/app_language.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/ports/language_preference_port.dart';

class LanguageSession extends ChangeNotifier {
  LanguageSession({LanguagePreferencePort? preferences}) : _preferences = preferences;

  final LanguagePreferencePort? _preferences;
  AppLanguage _terminalLanguage = AppLanguage.fallback;
  AppLanguage? _guestLanguage;

  AppLanguage get terminalLanguage => _terminalLanguage;
  AppLanguage get language => _guestLanguage ?? _terminalLanguage;

  Future<void> load() async {
    final result = await _preferences?.readLanguage();
    _update(() {
      _terminalLanguage = switch (result) {
        Ok<AppLanguage>(:final value) => value,
        Err<AppLanguage>() || null => AppLanguage.fallback,
      };
    });
  }

  Future<bool> selectForTerminal(AppLanguage language) async {
    _update(() {
      _terminalLanguage = language;
      _guestLanguage = null;
    });
    final result = await _preferences?.saveLanguage(language);
    return result == null || result.isOk;
  }

  void selectForGuest(AppLanguage language) => _update(() => _guestLanguage = language);

  void endGuestSession() => _update(() => _guestLanguage = null);

  void _update(VoidCallback change) {
    final previous = language;
    change();
    if (previous != language) {
      notifyListeners();
    }
  }
}
