import '../../domain/entities/habit.dart';
import '../../domain/repositories/habit_repository.dart';

class HabitRepositoryImpl implements HabitRepository {
  // TODO: Wire this to Isar in `lib/core/utils/isar_service.dart`.
  final List<Habit> _store = [];

  @override
  Future<void> addHabit(Habit habit) async {
    _store.add(habit);
  }

  @override
  Future<void> deleteHabit(String id) async {
    _store.removeWhere((h) => h.id == id);
  }

  @override
  Future<List<Habit>> getHabits() async {
    return List.unmodifiable(_store);
  }

  @override
  Future<void> markComplete(String id) async {
    final index = _store.indexWhere((h) => h.id == id);
    if (index == -1) return;
    final h = _store[index];
    _store[index] = h.copyWith(
      completions: h.completions + 1,
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<void> updateHabit(Habit habit) async {
    final index = _store.indexWhere((h) => h.id == habit.id);
    if (index == -1) return;
    _store[index] = habit;
  }

  @override
  Future<List<Habit>> getFocusedHabits() async {
    return _store.where((h) => h.isFocused).toList(growable: false);
  }

  @override
  Future<List<Habit>> getLooseHabits() async {
    return _store.where((h) => h.isLooseHabit).toList(growable: false);
  }
}
