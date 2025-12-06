class HabitLog {
  final String id;
  final String? habitId;
  final String userId;
  final String? routineId;
  final String? logType;
  final String? title;
  final DateTime completedAt;
  final DateTime createdAt;

  HabitLog({
    required this.id,
    this.habitId,
    required this.userId,
    this.routineId,
    this.logType,
    this.title,
    required this.completedAt,
    required this.createdAt,
  });

  factory HabitLog.fromMap(Map<String, dynamic> map) {
    return HabitLog(
      id: map['id'],
      habitId: map['habit_id'],
      userId: map['user_id'],
      routineId: map['routine_id'],
      logType: map['log_type'],
      title: map['title'],
      completedAt: DateTime.parse(map['completed_at']),
      createdAt: DateTime.parse(map['created_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'habit_id': habitId,
      'user_id': userId,
      'routine_id': routineId,
      'log_type': logType,
      'title': title,
      'completed_at': completedAt.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }
}
