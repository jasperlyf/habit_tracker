import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'sqlite_constants.dart';
import 'migrations.dart';

part 'app_database.g.dart';

// ==========================
// Drift table definitions
// ==========================

class Habits extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  TextColumn get category => text().withDefault(const Constant('general'))();
  TextColumn get frequency => text()(); // stored JSON
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class HabitLogs extends Table {
  TextColumn get id => text()();
  TextColumn get habitId => text().references(Habits, #id)();
  IntColumn get date => integer()();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class Routines extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class RoutineTasks extends Table {
  TextColumn get id => text()();
  TextColumn get routineId => text().references(Routines, #id)();
  TextColumn get payload => text()(); // full JSON payload for the activity
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class Settings extends Table {
  TextColumn get id => text()();
  TextColumn get themeMode => text().withDefault(const Constant('system'))();
  BoolColumn get notificationEnabled =>
      boolean().withDefault(const Constant(true))();
  IntColumn get reminderTime => integer().withDefault(const Constant(480))();
  IntColumn get lastSync => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class HistoryStats extends Table {
  TextColumn get id => text()(); // userId + day composite key
  TextColumn get userId => text()();
  TextColumn get day => text()(); // YYYY-MM-DD
  IntColumn get completedCount => integer().withDefault(const Constant(0))();
  IntColumn get totalCount => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

// ==========================
// Database
// ==========================

@DriftDatabase(
  tables: [Habits, HabitLogs, Routines, RoutineTasks, Settings, HistoryStats],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async => m.createAll(),
    onUpgrade: (m, from, to) => runMigrations(m, from, to),
  );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, SqliteConstants.dbFileName));
    return NativeDatabase(file);
  });
}
