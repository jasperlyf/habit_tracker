part of 'package:habit_tracker/core/database/app_database.dart';

class ProfileSettings extends Table {
  TextColumn get userId => text()();
  TextColumn get identityStatement => text().withDefault(const Constant(''))();
  TextColumn get traits => text().withDefault(const Constant('[]'))();
  IntColumn get defaultStartTime =>
      integer().withDefault(const Constant(720))();
  IntColumn get defaultEndTime => integer().withDefault(const Constant(780))();
  TextColumn get themeMode => text().withDefault(const Constant('system'))();
  TextColumn get aiCache => text().nullable()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {userId};
}
