import 'package:habit_tracker/core/database/app_database.dart';

abstract class HabitLocalDataSource {
  Future<List<Habit>> fetchHabits();
  Future<void> upsertHabit(HabitsCompanion habit);
  Future<void> deleteHabit(String id);
  Stream<List<Habit>> watchHabits();
}
