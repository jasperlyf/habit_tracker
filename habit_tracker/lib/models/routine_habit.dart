class RoutineHabit {
  final String id;
  final String routineId;
  final String habitId;
  final int? position;
  final DateTime createdAt;

  RoutineHabit({
    required this.id,
    required this.routineId,
    required this.habitId,
    this.position,
    required this.createdAt,
  });

  factory RoutineHabit.fromMap(Map<String, dynamic> map) {
    return RoutineHabit(
      id: map['id'],
      routineId: map['routine_id'],
      habitId: map['habit_id'],
      position: map['position'],
      createdAt: DateTime.parse(map['created_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'routine_id': routineId,
      'habit_id': habitId,
      'position': position,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
