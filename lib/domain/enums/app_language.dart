enum AppLanguage {
  english('en', 'English'),
  indonesian('id', 'Bahasa Indonesia');

  const AppLanguage(this.code, this.nativeName);

  static const AppLanguage fallback = AppLanguage.english;

  static AppLanguage fromCode(String? code) {
    final normalized = code?.trim().toLowerCase();
    for (final language in AppLanguage.values) {
      if (language.code == normalized) {
        return language;
      }
    }
    return fallback;
  }

  final String code;
  final String nativeName;
}
