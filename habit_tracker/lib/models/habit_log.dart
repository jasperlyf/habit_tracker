class HabitLog {
  final String id;
  final String habitId;
  final String userId;
  final DateTime completedAt;
  final DateTime createdAt;

  HabitLog({
    required this.id,
    required this.habitId,
    required this.userId,
    required this.completedAt,
    required this.createdAt,
  });

  factory HabitLog.fromMap(Map<String, dynamic> map) {
    return HabitLog(
      id: map['id'],
      habitId: map['habit_id'],
      userId: map['user_id'],
      completedAt: DateTime.parse(map['completed_at']),
      createdAt: DateTime.parse(map['created_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'habit_id': habitId,
      'user_id': userId,
      'completed_at': completedAt.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }
}
