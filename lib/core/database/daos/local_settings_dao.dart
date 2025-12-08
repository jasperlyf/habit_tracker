import 'package:drift/drift.dart';

import '../app_database.dart';

part 'local_settings_dao.g.dart';

@DriftAccessor(tables: [LocalSettings])
class LocalSettingsDao extends DatabaseAccessor<AppDatabase>
    with _$LocalSettingsDaoMixin {
  LocalSettingsDao(AppDatabase db) : super(db);

  Future<LocalSetting> loadOrCreate() async {
    final existing = await select(localSettings).getSingleOrNull();
    if (existing != null) return existing;
    final id = await into(localSettings).insert(const LocalSettingsCompanion());
    return (select(
      localSettings,
    )..where((tbl) => tbl.id.equals(id))).getSingle();
  }

  Future<void> updateTheme(LocalSetting setting, String theme) {
    return update(localSettings).replace(setting.copyWith(theme: theme));
  }

  Future<void> toggleNotifications(LocalSetting setting, bool enabled) {
    return update(
      localSettings,
    ).replace(setting.copyWith(notificationsEnabled: enabled));
  }

  Future<void> toggleBackup(LocalSetting setting, bool enabled) {
    return update(
      localSettings,
    ).replace(setting.copyWith(backupEnabled: enabled));
  }

  Future<void> updateLastBackup(LocalSetting setting, int timestamp) {
    return update(
      localSettings,
    ).replace(setting.copyWith(lastBackupAt: Value(timestamp)));
  }
}
