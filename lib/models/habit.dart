class Habit {
  final String id;
  final String userId;
  final String title;
  final String? description;
  final String? cue;
  final String? craving;
  final String? response;
  final String? reward;
  final String? routineId;
  final String? routineHabitId;
  final int streak;
  final DateTime? lastCheckAt;
  final bool isFocused;
  final bool isLoose;
  final String? mood;
  final bool notificationEnabled;
  final DateTime createdAt;
  final DateTime updatedAt;

  Habit({
    required this.id,
    required this.userId,
    required this.title,
    this.description,
    this.cue,
    this.craving,
    this.response,
    this.reward,
    this.routineId,
    this.routineHabitId,
    this.streak = 0,
    this.lastCheckAt,
    this.isFocused = false,
    this.isLoose = false,
    this.mood,
    this.notificationEnabled = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Habit.fromMap(Map<String, dynamic> map) {
    return Habit(
      id: map['id'],
      userId: map['user_id'],
      title: map['title'],
      description: map['description'],
      cue: map['cue'],
      craving: map['craving'],
      response: map['response'],
      reward: map['reward'],
      routineId: map['routine_id'],
      routineHabitId: map['routine_habit_id'],
      streak: map['streak'] ?? 0,
      lastCheckAt: map['last_check_at'] != null
          ? DateTime.parse(map['last_check_at'])
          : null,
      isFocused: map['is_focused'] ?? false,
      isLoose: map['is_loose'] ?? false,
      mood: map['mood']?.toString(),
      notificationEnabled: map['notification_enabled'] ?? false,
      createdAt: DateTime.parse(map['created_at']),
      updatedAt: DateTime.parse(map['updated_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'description': description,
      'cue': cue,
      'craving': craving,
      'response': response,
      'reward': reward,
      'routine_id': routineId,
      'routine_habit_id': routineHabitId,
      'streak': streak,
      'last_check_at': lastCheckAt?.toIso8601String(),
      'is_focused': isFocused,
      'is_loose': isLoose,
      'mood': mood,
      'notification_enabled': notificationEnabled,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
