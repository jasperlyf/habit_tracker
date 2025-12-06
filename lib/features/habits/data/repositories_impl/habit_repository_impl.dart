import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:habit_tracker/core/database/app_database.dart' as db;
import 'package:habit_tracker/core/database/app_database.dart';
import 'package:habit_tracker/core/database/daos/habit_dao.dart';
import 'package:habit_tracker/features/habits/domain/entities/habit.dart'
    as domain;
import 'package:habit_tracker/features/habits/domain/repositories/habit_repository.dart';
import 'package:habit_tracker/core/constants.dart' as core;

class HabitRepositoryImpl implements HabitRepository {
  HabitRepositoryImpl(this._habitDao);

  final HabitDao _habitDao;

  @override
  Future<void> addHabit(domain.Habit habit) async {
    await _habitDao.upsertHabit(_toCompanion(habit));
  }

  @override
  Future<void> deleteHabit(String id) async {
    await _habitDao.deleteHabit(id);
  }

  @override
  Future<List<domain.Habit>> getHabits() async {
    final rows = await _habitDao.allHabits();
    return rows.map(_mapHabit).toList();
  }

  @override
  Future<List<domain.Habit>> getFocusedHabits() async {
    final all = await getHabits();
    return all.where((habit) => habit.isFocused).toList();
  }

  @override
  Future<List<domain.Habit>> getLooseHabits() async {
    final all = await getHabits();
    return all.where((habit) => habit.isLooseHabit).toList();
  }

  @override
  Future<void> markComplete(String id) async {
    final log = HabitLogsCompanion.insert(
      id: _uuid(),
      habitId: Value(id),
      date: _nowMillis(),
      completed: const Value(true),
      createdAt: _nowMillis(),
    );
    await _habitDao.insertLog(log);
  }

  @override
  Future<void> updateHabit(domain.Habit habit) async {
    await _habitDao.upsertHabit(_toCompanion(habit));
  }

  HabitsCompanion _toCompanion(domain.Habit habit) {
    final payload = jsonEncode({
      'frequency': habit.frequency.index,
      'cue': habit.cue,
      'craving': habit.craving,
      'response': habit.response,
      'reward': habit.reward,
      'completions': habit.completions,
      'streak': habit.streak,
      'isFocused': habit.isFocused,
      'isLooseHabit': habit.isLooseHabit,
      'routineId': habit.routineId,
      'completedToday': habit.completedToday,
      'lastCheckAt': habit.lastCheckAt?.millisecondsSinceEpoch,
      'masteryTarget': habit.masteryTarget,
      'startTime': habit.startTime?.millisecondsSinceEpoch,
      'endTime': habit.endTime?.millisecondsSinceEpoch,
      'mood': habit.mood,
      'notificationEnabled': habit.notificationEnabled,
    });
    return HabitsCompanion(
      id: Value(habit.id),
      title: Value(habit.name),
      description: Value(habit.description ?? ''),
      category: Value('custom'),
      frequency: Value(payload),
      createdAt: Value(habit.createdAt.millisecondsSinceEpoch),
      updatedAt: Value(habit.updatedAt.millisecondsSinceEpoch),
    );
  }

  domain.Habit _mapHabit(db.Habit row) {
    final data = jsonDecode(row.frequency) as Map<String, dynamic>;
    return domain.Habit(
      id: row.id,
      name: row.title,
      cue: (data['cue'] as String?) ?? '',
      craving: (data['craving'] as String?) ?? '',
      response: (data['response'] as String?) ?? '',
      reward: (data['reward'] as String?) ?? '',
      frequency: core.Frequency.values[(data['frequency'] as int?) ?? 0],
      completions: data['completions'] as int? ?? 0,
      streak: data['streak'] as int? ?? 0,
      isFocused: data['isFocused'] as bool? ?? false,
      isLooseHabit: data['isLooseHabit'] as bool? ?? true,
      routineId: data['routineId'] as String?,
      completedToday: data['completedToday'] as bool? ?? false,
      lastCheckAt: _toDate(data['lastCheckAt']),
      masteryTarget: data['masteryTarget'] as int? ?? 21,
      startTime: _toDate(data['startTime']),
      endTime: _toDate(data['endTime']),
      mood: data['mood'] as String?,
      notificationEnabled: data['notificationEnabled'] as bool? ?? false,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row.updatedAt),
    );
  }

  DateTime? _toDate(dynamic value) {
    if (value == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(value as int);
  }

  int _nowMillis() => DateTime.now().millisecondsSinceEpoch;

  String _uuid() => DateTime.now().microsecondsSinceEpoch.toString();
}
