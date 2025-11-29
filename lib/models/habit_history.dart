class HabitHistory {
  final String id;
  final String habitId;
  final String userId;
  final DateTime completed21At;

  HabitHistory({
    required this.id,
    required this.habitId,
    required this.userId,
    required this.completed21At,
  });

  factory HabitHistory.fromMap(Map<String, dynamic> map) {
    return HabitHistory(
      id: map['id'],
      habitId: map['habit_id'],
      userId: map['user_id'],
      completed21At: DateTime.parse(map['completed_21_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'habit_id': habitId,
      'user_id': userId,
      'completed_21_at': completed21At.toIso8601String(),
    };
  }
}
