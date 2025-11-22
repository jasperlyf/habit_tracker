import '../../domain/entities/habit.dart';
import '../../domain/repositories/habit_repository.dart';

class HabitRepositoryImpl implements HabitRepository {
  // TODO: Wire this to Isar in `lib/core/utils/isar_service.dart`.
  final List<Habit> _store = [];
  bool _seeded = false;

  void _seed() {
    if (_seeded) return;
    final now = DateTime.now();
    _store.addAll([
      Habit(
        id: 'habit-1',
        name: 'Hydrate',
        cue: 'After waking up',
        craving: 'Feel refreshed',
        response: 'Drink 500ml water',
        reward: 'Clear mind',
        isFocused: false,
        isLooseHabit: true,
        completions: 3,
        createdAt: now,
        updatedAt: now,
      ),
      Habit(
        id: 'habit-2',
        name: 'Stretch',
        cue: 'Before coffee',
        craving: 'Loosen stiff muscles',
        response: '5-minute stretch',
        reward: 'Relaxed body',
        isFocused: false,
        isLooseHabit: false,
        routineId: 'routine-1',
        completions: 5,
        createdAt: now,
        updatedAt: now,
      ),
      Habit(
        id: 'habit-3',
        name: 'Plan the Day',
        cue: 'After breakfast',
        craving: 'Feel organized',
        response: 'Write top 3 tasks',
        reward: 'Clarity',
        isFocused: false,
        isLooseHabit: false,
        routineId: 'routine-1',
        completions: 2,
        createdAt: now,
        updatedAt: now,
      ),
    ]);
    _seeded = true;
  }

  @override
  Future<void> addHabit(Habit habit) async {
    _seed();
    _store.add(habit);
  }

  @override
  Future<void> deleteHabit(String id) async {
    _store.removeWhere((h) => h.id == id);
  }

  @override
  Future<List<Habit>> getHabits() async {
    _seed();
    return List.unmodifiable(_store);
  }

  @override
  Future<void> markComplete(String id) async {
    _seed();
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
    _seed();
    final index = _store.indexWhere((h) => h.id == habit.id);
    if (index == -1) return;
    _store[index] = habit;
  }

  @override
  Future<List<Habit>> getFocusedHabits() async {
    _seed();
    return _store.where((h) => h.isFocused).toList(growable: false);
  }

  @override
  Future<List<Habit>> getLooseHabits() async {
    _seed();
    return _store.where((h) => h.isLooseHabit).toList(growable: false);
  }
}
