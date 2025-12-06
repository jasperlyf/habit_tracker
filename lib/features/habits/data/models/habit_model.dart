import 'package:habit_tracker/core/constants.dart' as core;

import '../../domain/entities/habit.dart';

class HabitModel extends Habit {
  const HabitModel({
    required super.id,
    required super.name,
    super.cue,
    super.craving,
    super.response,
    super.reward,
    super.frequency,
    super.completions,
    super.streak,
    super.isFocused,
    super.isLooseHabit,
    super.routineId,
    super.completedToday,
    super.lastCheckAt,
    super.masteryTarget,
    super.startTime,
    super.endTime,
    super.mood,
    super.notificationEnabled,
    required super.createdAt,
    required super.updatedAt,
  });

  factory HabitModel.fromMap(Map<String, dynamic> map) {
    return HabitModel(
      id: map['id'] as String,
      name: map['name'] as String,
      cue: map['cue'] as String? ?? '',
      craving: map['craving'] as String? ?? '',
      response: map['response'] as String? ?? '',
      reward: map['reward'] as String? ?? '',
      frequency: core.Frequency.values[(map['frequency'] ?? 0) as int],
      completions: map['completions'] as int? ?? 0,
      streak: map['streak'] as int? ?? 0,
      isFocused: map['isFocused'] as bool? ?? false,
      isLooseHabit: map['isLooseHabit'] as bool? ?? true,
      routineId: map['routineId'] as String?,
      completedToday: map['completedToday'] as bool? ?? false,
      lastCheckAt: map['lastCheckAt'] != null
          ? DateTime.parse(map['lastCheckAt'] as String)
          : null,
      masteryTarget: map['masteryTarget'] as int? ??
          map['mastery_target'] as int? ??
          21,
      startTime: map['startTime'] != null
          ? DateTime.parse(map['startTime'] as String)
          : null,
      endTime: map['endTime'] != null
          ? DateTime.parse(map['endTime'] as String)
          : null,
      mood: map['mood'] as String?,
      notificationEnabled: map['notificationEnabled'] as bool? ??
          map['notification_enabled'] as bool? ??
          false,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'cue': cue,
      'craving': craving,
      'response': response,
      'reward': reward,
      'frequency': frequency.index,
      'completions': completions,
      'streak': streak,
      'isFocused': isFocused,
      'isLooseHabit': isLooseHabit,
      'routineId': routineId,
      'completedToday': completedToday,
      'lastCheckAt': lastCheckAt?.toIso8601String(),
      'masteryTarget': masteryTarget,
      'startTime': startTime?.toIso8601String(),
      'endTime': endTime?.toIso8601String(),
      'mood': mood,
      'notificationEnabled': notificationEnabled,
      'notification_enabled': notificationEnabled,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
