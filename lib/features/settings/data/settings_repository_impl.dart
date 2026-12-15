import '../domain/settings_repository.dart';
import 'app_settings_dao.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._dao);
  final AppSettingsDao _dao;

  @override
  Future<String?> get(String key) => _dao.get(key);

  @override
  Stream<String?> watch(String key) => _dao.watch(key);

  @override
  Future<void> set(String key, String value) => _dao.set(key, value);
}
