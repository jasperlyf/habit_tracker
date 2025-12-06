import 'package:drift/drift.dart';

part of 'package:habit_tracker/core/database/app_database.dart';

class Habits extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get title => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get cue => text().withDefault(const Constant(''))();
  TextColumn get craving => text().withDefault(const Constant(''))();
  TextColumn get response => text().withDefault(const Constant(''))();
  TextColumn get reward => text().withDefault(const Constant(''))();
  IntColumn get timeWindowStart => integer().withDefault(const Constant(0))();
  IntColumn get timeWindowEnd => integer().withDefault(const Constant(0))();
  IntColumn get masteryTarget => integer().withDefault(const Constant(21))();
  IntColumn get streak => integer().withDefault(const Constant(0))();
  IntColumn get lastCheckAt => integer().withDefault(const Constant(0))();
  BoolColumn get notificationEnabled =>
      boolean().withDefault(const Constant(false))();
  TextColumn get mood => text().withDefault(const Constant('neutral'))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class HabitLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get habitId => text().references(Habits, #id)();
  IntColumn get loggedAt => integer()();
  TextColumn get type => text()();
  TextColumn get note => text().withDefault(const Constant(''))();
}
