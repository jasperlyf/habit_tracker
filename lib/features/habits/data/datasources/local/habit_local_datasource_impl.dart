import 'package:habit_tracker/core/database/app_database.dart';
import 'habit_local_datasource.dart';

class HabitLocalDataSourceImpl implements HabitLocalDataSource {
  HabitLocalDataSourceImpl(this._db);

  final AppDatabase _db;

  @override
  Future<void> deleteHabit(String id) {
    return (_db.delete(_db.habits)..where((tbl) => tbl.id.equals(id))).go();
  }

  @override
  Future<List<Habit>> fetchHabits() {
    return _db.select(_db.habits).get();
  }

  @override
  Future<void> upsertHabit(HabitsCompanion habit) {
    return _db.into(_db.habits).insertOnConflictUpdate(habit);
  }

  @override
  Stream<List<Habit>> watchHabits() {
    return _db.select(_db.habits).watch();
  }
}
