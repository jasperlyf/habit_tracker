import 'package:habit_tracker/core/database/app_database.dart';

abstract class ProfileLocalDataSource {
  Future<ProfileSetting?> fetchProfile(String userId);
  Future<void> saveProfile(ProfileSettingsCompanion profile);
}
