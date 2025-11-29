import 'package:habit_tracker/models/habit_log.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class SupabaseHistoryService {
  SupabaseHistoryService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;
  final _uuid = const Uuid();

  Future<void> _log({
    required String logType,
    String? habitId,
    String? routineId,
    String? title,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    final now = DateTime.now().toIso8601String();
    try {
      await _client.from('habit_logs').insert({
        'id': _uuid.v4(),
        'habit_id': habitId,
        'routine_id': routineId,
        'log_type': logType,
        'title': title,
        'user_id': user.id,
        'completed_at': now,
        'created_at': now,
      });
    } catch (_) {
      // swallow history log errors to avoid blocking main flows (e.g. FK issues)
    }
  }

  Future<void> logRoutineCreate(String routineId, {String? title}) async =>
      _log(logType: 'routine_create', routineId: routineId, title: title);

  Future<void> logRoutineUpdate(String routineId, {String? title}) async =>
      _log(logType: 'routine_update', routineId: routineId, title: title);

  Future<void> logRoutineDelete(String routineId, {String? title}) async =>
      _log(logType: 'routine_delete', routineId: routineId, title: title);

  String _habitTitle(String habitId, String? title) {
    final trimmed = title?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return 'Habit ID: $habitId';
    }
    return '$trimmed (ID: $habitId)';
  }

  Future<void> logHabitCreate(String habitId, {String? title}) async =>
      _log(
        logType: 'habit_create',
        habitId: habitId,
        title: _habitTitle(habitId, title),
      );

  Future<void> logHabitUpdate(String habitId, {String? title}) async =>
      _log(
        logType: 'habit_update',
        habitId: habitId,
        title: _habitTitle(habitId, title),
      );

  Future<void> logHabitDelete(String habitId, {String? title}) async =>
      _log(
        logType: 'habit_delete',
        title: _habitTitle(habitId, title),
      );

  Future<void> logHabitCheckin(String habitId, {String? title}) async =>
      _log(logType: 'habit_checkin', habitId: habitId, title: title);

  Future<bool> clearLogs() async {
    final user = _client.auth.currentUser;
    if (user == null) return false;
    try {
      await _client.from('habit_logs').delete().eq('user_id', user.id);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> detachHabitLogs(String habitId) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    try {
      await _client
          .from('habit_logs')
          .update({'habit_id': null})
          .eq('habit_id', habitId)
          .eq('user_id', user.id);
    } catch (_) {
      // ignore detachment errors
    }
  }

  Future<void> detachRoutineLogs(String routineId) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    try {
      await _client
          .from('habit_logs')
          .update({'routine_id': null})
          .eq('routine_id', routineId)
          .eq('user_id', user.id);
    } catch (_) {
      // ignore detachment errors
    }
  }

  Future<List<HabitLog>> fetchLogs() async {
    final user = _client.auth.currentUser;
    if (user == null) return [];
    final res = await _client
        .from('habit_logs')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
    return (res as List)
        .map((e) => HabitLog.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}
