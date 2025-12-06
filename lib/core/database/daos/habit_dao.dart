import 'package:drift/drift.dart';

import '../app_database.dart';

part 'habit_dao.g.dart';

@DriftAccessor(tables: [Habits])
class HabitDao extends DatabaseAccessor<AppDatabase> with _$HabitDaoMixin {
  HabitDao(AppDatabase db) : super(db);

  Future<int> createHabit(HabitsCompanion companion) => into(habits).insert(companion);
  Stream<List<Habit>> watchHabits() => select(habits).watch();
  Future<List<Habit>> fetchHabits() => select(habits).get();
  Future<bool> updateHabit(Habit habit) => update(habits).replace(habit);
  Future<int> deleteHabit(int id) => (delete(habits)..where((tbl) => tbl.id.equals(id))).go();
}
