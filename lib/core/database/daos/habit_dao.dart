import 'package:drift/drift.dart';

import '../app_database.dart' as db;
import '../app_database.dart';

class HabitDao {
  HabitDao(this._db);

  final AppDatabase _db;

  Future<List<db.Habit>> allHabits() => _db.select(_db.habits).get();

  Stream<List<db.Habit>> watchHabits() => _db.select(_db.habits).watch();

  Future<void> upsertHabit(HabitsCompanion habit) async {
    await _db.into(_db.habits).insertOnConflictUpdate(habit);
  }

  Future<void> deleteHabit(String habitId) async {
    await (_db.delete(_db.habits)..where((tbl) => tbl.id.equals(habitId))).go();
  }

  Future<List<db.HabitLog>> logsForHabit(String habitId) {
    return (_db.select(_db.habitLogs)
          ..where((tbl) => tbl.habitId.equals(habitId))
          ..orderBy([(t) => OrderingTerm.desc(t.date)]))
        .get();
  }

  Future<void> insertLog(HabitLogsCompanion log) async {
    await _db.into(_db.habitLogs).insertOnConflictUpdate(log);
  }

  Future<void> deleteLogs(String habitId) async {
    await (_db.delete(_db.habitLogs)..where((tbl) => tbl.habitId.equals(habitId)))
        .go();
  }
}
