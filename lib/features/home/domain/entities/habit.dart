import 'package:equatable/equatable.dart';
import 'package:habit_tracker/core/constants.dart' as core;

class Habit extends Equatable {
  final String id;
  final String name;
  final String cue;
  final String craving;
  final String response;
  final String reward;
  final core.Frequency frequency;
  final int completions;
  final int streak;
  final bool isFocused;
  final bool isLooseHabit;
  final String? routineId;
  final bool completedToday;
  final DateTime? lastCheckAt;
  final int masteryTarget;
  final DateTime? startTime;
  final DateTime? endTime;
  final String? mood;
  final bool notificationEnabled;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Habit({
    required this.id,
    required this.name,
    this.cue = '',
    this.craving = '',
    this.response = '',
    this.reward = '',
    this.frequency = core.Frequency.daily,
    this.completions = 0,
    this.streak = 0,
    this.isFocused = false,
    this.isLooseHabit = true,
    this.routineId,
    this.completedToday = false,
    this.lastCheckAt,
    this.masteryTarget = 21,
    this.startTime,
    this.endTime,
    this.mood,
    this.notificationEnabled = false,
    required this.createdAt,
    required this.updatedAt,
  });

  Habit copyWith({
    String? id,
    String? name,
    String? cue,
    String? craving,
    String? response,
    String? reward,
    core.Frequency? frequency,
    int? completions,
    int? streak,
    bool? isFocused,
    bool? isLooseHabit,
    String? routineId,
    bool? completedToday,
    DateTime? lastCheckAt,
    int? masteryTarget,
    DateTime? startTime,
    DateTime? endTime,
    String? mood,
    bool? notificationEnabled,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Habit(
      id: id ?? this.id,
      name: name ?? this.name,
      cue: cue ?? this.cue,
      craving: craving ?? this.craving,
      response: response ?? this.response,
      reward: reward ?? this.reward,
      frequency: frequency ?? this.frequency,
      completions: completions ?? this.completions,
      streak: streak ?? this.streak,
      isFocused: isFocused ?? this.isFocused,
      isLooseHabit: isLooseHabit ?? this.isLooseHabit,
      routineId: routineId ?? this.routineId,
      completedToday: completedToday ?? this.completedToday,
      lastCheckAt: lastCheckAt ?? this.lastCheckAt,
      masteryTarget: masteryTarget ?? this.masteryTarget,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      mood: mood ?? this.mood,
      notificationEnabled:
          notificationEnabled ?? this.notificationEnabled,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    cue,
    craving,
    response,
    reward,
    frequency,
    completions,
    streak,
    isFocused,
    isLooseHabit,
    routineId,
    completedToday,
    lastCheckAt,
    masteryTarget,
    startTime,
    endTime,
    mood,
    notificationEnabled,
    createdAt,
    updatedAt,
  ];
}
