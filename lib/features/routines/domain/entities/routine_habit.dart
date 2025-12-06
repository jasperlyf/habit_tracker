import 'habit.dart';

class RoutineHabit {
  final String id;
  final String routineId;
  final String? habitId;
  final String name;
  final String? description;
  final DateTime? startTime;
  final DateTime? endTime;
  final bool isGoodActivity;
  final bool isConvertibleToHabit;

  final int? position;
  final DateTime createdAt;

  RoutineHabit({
    required this.id,
    required this.routineId,
    this.habitId,
    required this.name,
    this.description,
    this.startTime,
    this.endTime,
    this.position,
    required this.isGoodActivity,
    required this.isConvertibleToHabit,
    required this.createdAt,
  });

  /// Promote this activity into a Habit that stays linked back to the routine.
  Habit toHabit({required String userId, String? habitIdOverride}) {
    final now = DateTime.now();
    return Habit(
      id: habitIdOverride ?? habitId ?? id,
      userId: userId,
      title: name,
      description: description,
      cue: startTime != null
          ? 'Starts at ${startTime!.toIso8601String()}'
          : null,
      response: description,
      routineId: routineId,
      routineHabitId: id,
      isFocused: false,
      isLoose: false,
      createdAt: createdAt,
      updatedAt: now,
    );
  }

  factory RoutineHabit.fromMap(Map<String, dynamic> map) {
    return RoutineHabit(
      id: map['id'],
      routineId: map['routine_id'],
      habitId: map['habit_id'],
      name: map['name'] ?? '',
      description: map['description'],
      startTime: map['start_time'] != null
          ? DateTime.parse(map['start_time'])
          : null,
      endTime: map['end_time'] != null ? DateTime.parse(map['end_time']) : null,
      position: map['position'],
      isGoodActivity: map['is_good_activity'] ?? true,
      isConvertibleToHabit: map['is_convertible_to_habit'] ?? false,
      createdAt: DateTime.parse(map['created_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'routine_id': routineId,
      'habit_id': habitId,
      'name': name,
      'description': description,
      'start_time': startTime?.toIso8601String(),
      'end_time': endTime?.toIso8601String(),
      'position': position,
      'is_good_activity': isGoodActivity,
      'is_convertible_to_habit': isConvertibleToHabit,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
