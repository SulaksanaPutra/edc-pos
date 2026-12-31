import 'package:pos/domain/enums/app_language.dart';
import 'package:pos/domain/value_objects/result.dart';

abstract interface class LanguagePreferencePort {
  Future<Result<AppLanguage>> readLanguage();
  Future<Result<AppLanguage>> saveLanguage(AppLanguage language);
}
