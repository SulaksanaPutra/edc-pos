enum AppLanguage {
  english('en', 'English'),
  indonesian('id', 'Bahasa Indonesia');

  const AppLanguage(this.wireValue, this.nativeName);

  static const AppLanguage fallback = AppLanguage.english;

  static AppLanguage fromWireValue(String? value) {
    final normalized = value?.trim().toLowerCase();
    for (final language in AppLanguage.values) {
      if (language.wireValue == normalized) {
        return language;
      }
    }
    return fallback;
  }

  final String wireValue;
  final String nativeName;
}
