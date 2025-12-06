part of 'package:habit_tracker/core/database/app_database.dart';

class Routines extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get color => text().withDefault(const Constant('#FFFFFF'))();
  IntColumn get startTime => integer().withDefault(const Constant(0))();
  IntColumn get endTime => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class RoutineActivities extends Table {
  TextColumn get id => text()();
  TextColumn get routineId => text().references(Routines, #id)();
  TextColumn get title => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  IntColumn get startTime => integer().withDefault(const Constant(0))();
  IntColumn get endTime => integer().withDefault(const Constant(0))();
  IntColumn get durationMinutes => integer().withDefault(const Constant(0))();
  IntColumn get orderIndex => integer().withDefault(const Constant(0))();
  TextColumn get convertedHabitId => text().nullable()();
  TextColumn get mood => text().withDefault(const Constant('neutral'))();

  @override
  Set<Column> get primaryKey => {id};
}

class RoutineHabits extends Table {
  TextColumn get id => text()();
  TextColumn get routineId => text().references(Routines, #id)();
  TextColumn get habitId => text().references(Habits, #id)();
  TextColumn get activityId =>
      text().nullable().references(RoutineActivities, #id)();
  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}
