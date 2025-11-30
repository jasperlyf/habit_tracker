import 'package:habit_tracker/features/home/domain/entities/habit.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DailyProgressService {
  DailyProgressService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<void> ensureDayEntry({
    required DateTime day,
    required List<Habit> habits,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    final normalized = DateTime(day.year, day.month, day.day);
    final dayString = _formatDay(normalized);
    final snapshot = await _buildEntries(normalized, habits);
    final payload = {
      'user_id': user.id,
      'day': dayString,
      'total_habits': snapshot.total,
      'completed_habits': snapshot.completed,
      'entries': snapshot.details,
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    await _client.from('daily_progress').upsert(
          payload,
          onConflict: 'user_id,day',
        );
  }

  Future<_EntriesSnapshot> _buildEntries(
    DateTime day,
    List<Habit> habits,
  ) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return _EntriesSnapshot.empty();
    }
    final startUtc = DateTime.utc(day.year, day.month, day.day);
    final endUtc = startUtc.add(const Duration(days: 1));
    final logs = await _client
        .from('habit_logs')
        .select('habit_id, title, completed_at')
        .eq('user_id', user.id)
        .eq('log_type', 'habit_checkin')
        .gte('completed_at', startUtc.toIso8601String())
        .lt('completed_at', endUtc.toIso8601String());
    final logLookup = <String, Map<String, dynamic>>{};
    for (final raw in logs as List<dynamic>) {
      final map = Map<String, dynamic>.from(raw as Map);
      final habitId = map['habit_id']?.toString();
      if (habitId != null) {
        logLookup[habitId] = map;
      }
    }

    final details = <Map<String, dynamic>>[];
    for (final habit in habits) {
      final log = logLookup[habit.id];
      details.add({
        'habit_id': habit.id,
        'habit_name': habit.name,
        'completed': log != null,
        'completed_at': log?['completed_at'],
        'streak_after_check': habit.streak,
        'mastery_progress': habit.completions,
      });
      logLookup.remove(habit.id);
    }
    // Include logs for habits that might have been deleted.
    for (final remaining in logLookup.entries) {
      details.add({
        'habit_id': remaining.key,
        'habit_name': remaining.value['title']?.toString() ?? 'Habit',
        'completed': true,
        'completed_at': remaining.value['completed_at'],
      });
    }
    final completedCount =
        details.where((entry) => entry['completed'] == true).length;
    return _EntriesSnapshot(
      details: details,
      completed: completedCount,
      total: details.length,
    );
  }

  String _formatDay(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
}

class _EntriesSnapshot {
  final List<Map<String, dynamic>> details;
  final int completed;
  final int total;

  _EntriesSnapshot({
    required this.details,
    required this.completed,
    required this.total,
  });

  factory _EntriesSnapshot.empty() =>
      _EntriesSnapshot(details: const [], completed: 0, total: 0);
}
