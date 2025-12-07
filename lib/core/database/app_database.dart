import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

@DataClassName('Habit')
class Habits extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get userId => text()();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  TextColumn get icon => text().nullable()();
  TextColumn get color => text().nullable()();
  TextColumn get frequencyType => text()();
  IntColumn get frequencyValue => integer().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
}

@DataClassName('Routine')
class Routines extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get userId => text()();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  TextColumn get icon => text().nullable()();
  TextColumn get color => text().nullable()();
  TextColumn get scheduledTime => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
}

@DataClassName('RoutineItem')
class RoutineItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get routineId => integer()();
  TextColumn get title => text()();
  BoolColumn get isOptional => boolean().withDefault(const Constant(false))();
  IntColumn get position => integer()();
  IntColumn get createdAt => integer()();
  IntColumn get durationMinutes => integer().withDefault(const Constant(5))();
}

@DataClassName('CompletionLog')
class CompletionLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get habitId => integer().nullable()();
  IntColumn get routineId => integer().nullable()();
  TextColumn get date => text()();
  IntColumn get completedAt => integer()();
}

@DataClassName('LocalSetting')
class LocalSettings extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get theme => text().withDefault(const Constant('light'))();
  BoolColumn get notificationsEnabled =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get backupEnabled => boolean().withDefault(const Constant(true))();
  IntColumn get lastBackupAt => integer().nullable()();
}

@DataClassName('LocalSubscription')
class LocalSubscriptions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get plan => text()();
  BoolColumn get isPremium => boolean()();
  IntColumn get expiresAt => integer().nullable()();
  IntColumn get lastSyncedAt => integer()();
}

@DriftDatabase(
  tables: [
    Habits,
    Routines,
    RoutineItems,
    CompletionLogs,
    LocalSettings,
    LocalSubscriptions,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 4) {
        await m.database.customStatement(
          'DROP TABLE IF EXISTS onboarding_profiles',
        );
      }
      if (from < 5) {
        await m.addColumn(routineItems, routineItems.durationMinutes);
      }
    },
  );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'habit_tracker.db'));
    if (!await file.exists()) {
      await file.create(recursive: true);
    }
    return NativeDatabase(file);
  });
}
