import '../app_database.dart';

class SettingsDao {
  SettingsDao(this._db);

  final AppDatabase _db;

  Future<Setting?> fetchSettings() async {
    return _db.select(_db.settings).getSingleOrNull();
  }

  Future<void> saveSettings(SettingsCompanion settings) async {
    await _db.into(_db.settings).insertOnConflictUpdate(settings);
  }
}
