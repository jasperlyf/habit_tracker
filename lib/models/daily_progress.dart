import 'package:equatable/equatable.dart';

class DailyProgress extends Equatable {
  final String id;
  final String userId;
  final DateTime day;
  final int totalHabits;
  final int completedHabits;
  final List<DailyHabitEntry> entries;
  final DateTime createdAt;
  final DateTime updatedAt;

  const DailyProgress({
    required this.id,
    required this.userId,
    required this.day,
    required this.totalHabits,
    required this.completedHabits,
    required this.entries,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isComplete =>
      totalHabits > 0 && completedHabits >= totalHabits;

  factory DailyProgress.fromMap(Map<String, dynamic> map) {
    return DailyProgress(
      id: map['id'].toString(),
      userId: map['user_id'].toString(),
      day: DateTime.parse(map['day'].toString()),
      totalHabits: map['total_habits'] as int? ?? 0,
      completedHabits: map['completed_habits'] as int? ?? 0,
      entries: (map['entries'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(DailyHabitEntry.fromMap)
          .toList(growable: false),
      createdAt: DateTime.parse(map['created_at'].toString()),
      updatedAt: DateTime.parse(map['updated_at'].toString()),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'day': day.toUtc().toIso8601String(),
        'total_habits': totalHabits,
        'completed_habits': completedHabits,
        'entries': entries.map((e) => e.toMap()).toList(),
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };

  @override
  List<Object?> get props => [
        id,
        userId,
        day,
        totalHabits,
        completedHabits,
        entries,
        createdAt,
        updatedAt,
      ];
}

class DailyHabitEntry extends Equatable {
  final String habitId;
  final String habitName;
  final bool completed;
  final int? streakAfterCheck;
  final DateTime? completedAt;
  final int? masteryProgress;

  const DailyHabitEntry({
    required this.habitId,
    required this.habitName,
    required this.completed,
    this.streakAfterCheck,
    this.completedAt,
    this.masteryProgress,
  });

  factory DailyHabitEntry.fromMap(Map<String, dynamic> map) {
    return DailyHabitEntry(
      habitId: map['habit_id'].toString(),
      habitName: map['habit_name']?.toString() ?? '',
      completed: map['completed'] == true,
      streakAfterCheck: map['streak_after_check'] as int?,
      completedAt: map['completed_at'] != null
          ? DateTime.parse(map['completed_at'].toString())
          : null,
      masteryProgress: map['mastery_progress'] as int?,
    );
  }

  Map<String, dynamic> toMap() => {
        'habit_id': habitId,
        'habit_name': habitName,
        'completed': completed,
        if (streakAfterCheck != null) 'streak_after_check': streakAfterCheck,
        if (completedAt != null)
          'completed_at': completedAt!.toUtc().toIso8601String(),
        if (masteryProgress != null) 'mastery_progress': masteryProgress,
      };

  @override
  List<Object?> get props => [
        habitId,
        habitName,
        completed,
        streakAfterCheck,
        completedAt,
        masteryProgress,
      ];
}
