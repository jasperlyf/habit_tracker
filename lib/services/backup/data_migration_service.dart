import 'dart:convert';

import 'package:habit_tracker/core/database/app_database.dart';
import 'package:habit_tracker/core/database/daos/habit_dao.dart';
import 'package:habit_tracker/core/database/daos/routine_dao.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Migrates existing Supabase habit/routine data into local SQLite.
class DataMigrationService {
  DataMigrationService({
    SupabaseClient? client,
    required HabitDao habitDao,
    required RoutineDao routineDao,
  })  : _client = client ?? Supabase.instance.client,
        _habitDao = habitDao,
        _routineDao = routineDao;

  final SupabaseClient _client;
  final HabitDao _habitDao;
  final RoutineDao _routineDao;

  Future<void> migrate() async {
    final user = _client.auth.currentUser;
    if (user == null) return;

    final rawHabits = await _client.from('habits').select().eq('user_id', user.id);
    for (final item in rawHabits as List<dynamic>) {
      final map = Map<String, dynamic>.from(item as Map);
      final habit = HabitsCompanion(
        id: Value(map['id'].toString()),
        title: Value(map['title'] as String? ?? ''),
        description: Value(map['description'] as String?),
        category: Value(map['category'] as String? ?? 'supabase'),
        frequency: Value(jsonEncode(map['frequency'] ?? {})),
        createdAt: Value(DateTime.parse(map['created_at']).millisecondsSinceEpoch),
        updatedAt: Value(DateTime.parse(map['updated_at']).millisecondsSinceEpoch),
      );
      await _habitDao.upsertHabit(habit);
    }

    final rawRoutines =
        await _client.from('routines').select('*, routine_tasks(*)').eq('user_id', user.id);
    for (final item in rawRoutines as List<dynamic>) {
      final routine = Map<String, dynamic>.from(item as Map);
      final routineCompanion = RoutinesCompanion(
        id: Value(routine['id'].toString()),
        title: Value(routine['title'] as String? ?? ''),
        description: Value(routine['description'] as String?),
        createdAt: Value(DateTime.parse(routine['created_at']).millisecondsSinceEpoch),
        updatedAt: Value(DateTime.parse(routine['updated_at']).millisecondsSinceEpoch),
      );
      await _routineDao.upsertRoutine(routineCompanion);
      final tasks = routine['routine_tasks'] as List<dynamic>? ?? const [];
      for (final task in tasks) {
        final t = Map<String, dynamic>.from(task as Map);
        final taskCompanion = RoutineTasksCompanion(
          id: Value(t['id'].toString()),
          routineId: Value(routine['id'].toString()),
          title: Value(t['title'] as String? ?? ''),
          isDone: Value(t['is_done'] as bool? ?? false),
          dueTime: Value(t['due_time'] as int?),
          createdAt: Value(DateTime.parse(t['created_at']).millisecondsSinceEpoch),
        );
        await _routineDao.saveTask(taskCompanion);
      }
    }
  }
}
