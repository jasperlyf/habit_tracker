import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class SupabaseRoutineHabitService {
  SupabaseRoutineHabitService({SupabaseClient? client})
      : _client = client ?? _tryGetClient();

  final SupabaseClient? _client;
  final _uuid = const Uuid();

  static SupabaseClient? _tryGetClient() {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> fetchActivities(String routineId) async {
    final client = _client;
    if (client == null) return [];
    final res = await client
        .from('routine_habits')
        .select()
        .eq('routine_id', routineId)
        .order('position');
    return (res as List<dynamic>).map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      return {
        'id': m['id']?.toString(),
        'habitId': m['habit_id']?.toString(),
        'name': m['name'] ?? m['title'],
        'description': m['description'],
        // minutes optional; compute client-side if needed
        'start_time': m['start_time'],
        'end_time': m['end_time'],
        'isGood': m['is_good_activity'],
        'workOn': m['is_convertible_to_habit'],
        'position': m['position'],
      };
    }).toList();
  }

  Future<void> replaceActivities({
    required String routineId,
    required List<Map<String, dynamic>> activities,
  }) async {
    final client = _client;
    if (client == null) return;
    final user = client.auth.currentUser;

    // Normalize payload for Supabase columns. Caller must supply a valid
    // habitId (FK) for each activity if the backend enforces it. If the
    // activity is marked convertible to a habit and no habitId exists, we
    // create a habit to obtain an id.
    final payload = <Map<String, dynamic>>[];
    for (final raw in activities) {
      final id = raw['id']?.toString();
      final routineHabitId = (id != null && id.length == 36) ? id : _uuid.v4();
      final isConvertible = (raw['isConvertibleToHabit'] ??
              raw['is_convertible_to_habit'] ??
              raw['workOn']) ==
          true;
      String? habitId = raw['habitId']?.toString();

      if (isConvertible && (habitId == null || habitId.isEmpty)) {
        if (user == null) {
          throw StateError(
            'Cannot create habit for convertible activity without an authenticated user.',
          );
        }
        habitId = await _createHabitForActivity(
          client: client,
          userId: user.id,
          routineId: routineId,
          routineHabitId: routineHabitId,
          activity: raw,
        );
      }

      payload.add({
        'id': routineHabitId,
        'routine_id': routineId,
        'habit_id': habitId,
        'name': raw['name'] ?? raw['title'],
        'description': raw['description'],
        'start_time': raw['start_time'],
        'end_time': raw['end_time'],
        'is_good_activity': raw['isGood'],
        'is_convertible_to_habit': raw['workOn'] ?? false,
        'position': raw['position'],
      });
    }

    await client.from('routine_habits').delete().eq('routine_id', routineId);
    if (payload.isNotEmpty) {
      await client.from('routine_habits').insert(payload);
    }
  }

  Future<String> _createHabitForActivity({
    required SupabaseClient client,
    required String userId,
    required String routineId,
    required String routineHabitId,
    required Map<String, dynamic> activity,
  }) async {
    final newHabitId = await _nextHabitId(client);
    final now = DateTime.now().toIso8601String();
    final title = (activity['name'] ?? activity['title'] ?? 'Activity')
        .toString()
        .trim();
    final res = await client
        .from('habits')
        .insert({
          'id': newHabitId,
          'user_id': userId,
          'title': title.isEmpty ? 'Activity' : title,
          'description': activity['description'],
          'cue': activity['start_time'],
          'craving': null,
          'response': activity['description'],
          'reward': null,
          'routine_id': routineId,
          'routine_habit_id': routineHabitId,
          'is_focused': false,
          'is_loose': false,
          'created_at': now,
          'updated_at': now,
        })
        .select('id')
        .maybeSingle();
    final id = res?['id']?.toString() ?? newHabitId;
    if (id.isEmpty) {
      throw StateError('Failed to create habit for convertible activity.');
    }
    return id;
  }

  Future<String> _nextHabitId(SupabaseClient client) async {
    try {
      final res = await client
          .from('habits')
          .select('id')
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      final lastIdRaw = res?['id']?.toString();
      final lastInt = int.tryParse(lastIdRaw ?? '');
      if (lastInt != null) {
        return (lastInt + 1).toString();
      }
    } catch (_) {
      // fall through to UUID
    }
    return _uuid.v4();
  }
}
