import '../entities/habit.dart';

abstract class HabitRepository {
  Future<List<Habit>> getHabits();
  Future<void> addHabit(Habit habit);
  Future<void> updateHabit(Habit habit);
  Future<void> deleteHabit(String id);
  Future<void> markComplete(String id);
  Future<List<Habit>> getFocusedHabits();
  Future<List<Habit>> getLooseHabits();
}
