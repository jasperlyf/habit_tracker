import 'package:habit_tracker/core/database/app_database.dart';

import 'profile_local_datasource.dart';

class ProfileLocalDataSourceImpl implements ProfileLocalDataSource {
  ProfileLocalDataSourceImpl(this._db);

  final AppDatabase _db;

  @override
  Future<ProfileSetting?> fetchProfile(String userId) async {
    final query = _db.select(_db.profileSettings)
      ..where((tbl) => tbl.userId.equals(userId));
    return query.getSingleOrNull();
  }

  @override
  Future<void> saveProfile(ProfileSettingsCompanion profile) {
    return _db.into(_db.profileSettings).insertOnConflictUpdate(profile);
  }
}
