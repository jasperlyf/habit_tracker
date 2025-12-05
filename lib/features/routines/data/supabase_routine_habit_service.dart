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

  Future<Map<String, String>> replaceActivities({
    required String routineId,
    required List<Map<String, dynamic>> activities,
  }) async {
    final client = _client;
    if (client == null) return {};
    final user = client.auth.currentUser;
    if (user == null) return {};

    // Normalize payload for Supabase columns. Caller must supply a valid
    // habitId (FK) for each activity if the backend enforces it. If the
    // activity is marked convertible to a habit and no habitId exists, we
    // create a habit to obtain an id.
    final payload = <Map<String, dynamic>>[];
    final moodUpdates = <Map<String, String?>>[];
    final linkedHabits = <String, String>{};
    for (final raw in activities) {
      final id = raw['id']?.toString();
      final routineHabitId = (id != null && id.length == 36) ? id : _uuid.v4();
      final isConvertible =
          (raw['isConvertibleToHabit'] ??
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

      final mood = _moodFromFlag(raw['isGood']);
      if (habitId != null && habitId.isNotEmpty && mood != null) {
        moodUpdates.add({'id': habitId, 'mood': mood});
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
      if (habitId != null && habitId.isNotEmpty) {
        linkedHabits[routineHabitId] = habitId;
      }
    }

    await client
        .from('routine_habits')
        .delete()
        .eq('routine_id', routineId)
        .eq('user_id', user.id);
    if (payload.isNotEmpty) {
      await client
          .from('routine_habits')
          .insert(
            payload.map((entry) => {...entry, 'user_id': user.id}).toList(),
          );
    }
    for (final update in moodUpdates) {
      final habitId = update['id'];
      if (habitId == null) continue;
      await client
          .from('habits')
          .update({'mood': update['mood']})
          .eq('id', habitId);
    }
    final now = DateTime.now().toIso8601String();
    for (final entry in payload) {
      final habitId = entry['habit_id']?.toString();
      if (habitId == null || habitId.isEmpty) continue;
      await client
          .from('habits')
          .update({
            'routine_id': entry['routine_id'],
            'routine_habit_id': entry['id'],
            'is_loose': false,
            'updated_at': now,
          })
          .eq('id', habitId);
    }
    return linkedHabits;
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
          'start_time': activity['start_time'],
          'end_time': activity['end_time'],
          'mood': _moodFromFlag(activity['isGood']),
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

  Future<Map<String, dynamic>?> fetchHabitActivity(
    String routineId,
    String habitId,
  ) async {
    final client = _client;
    if (client == null) return null;
    final user = client.auth.currentUser;
    if (user == null) return null;
    final res = await client
        .from('routine_habits')
        .select()
        .eq('routine_id', routineId)
        .eq('habit_id', habitId)
        .eq('user_id', user.id)
        .maybeSingle();
    if (res == null) return null;
    final map = Map<String, dynamic>.from(res as Map);
    return {
      'id': map['id']?.toString(),
      'habitId': map['habit_id']?.toString(),
      'name': map['name'] ?? map['title'],
      'description': map['description'],
      'start_time': map['start_time'],
      'end_time': map['end_time'],
      'position': map['position'],
    };
  }

  Future<String> attachHabitToRoutine({
    required String routineId,
    required String habitId,
    required String title,
    String? description,
    required String startIso,
    required String endIso,
  }) async {
    final client = _client;
    if (client == null) {
      throw StateError('Supabase client unavailable');
    }
    final user = client.auth.currentUser;
    if (user == null) {
      throw StateError('User must be authenticated to attach habit.');
    }
    final id = _uuid.v4();
    final position = await _nextPosition(routineId, user.id);
    await client.from('routine_habits').insert({
      'id': id,
      'routine_id': routineId,
      'habit_id': habitId,
      'name': title,
      'description': description,
      'start_time': startIso,
      'end_time': endIso,
      'is_good_activity': null,
      'is_convertible_to_habit': true,
      'position': position,
      'user_id': user.id,
    });
    return id;
  }

  Future<void> removeHabitFromRoutine(String routineId, String habitId) async {
    final client = _client;
    if (client == null) return;
    final user = client.auth.currentUser;
    if (user == null) return;
    await client
        .from('routine_habits')
        .delete()
        .eq('routine_id', routineId)
        .eq('habit_id', habitId)
        .eq('user_id', user.id);
  }

  Future<int> _nextPosition(String routineId, String userId) async {
    final client = _client;
    if (client == null) return 1;
    try {
      final res = await client
          .from('routine_habits')
          .select('position')
          .eq('routine_id', routineId)
          .eq('user_id', userId)
          .order('position', ascending: false)
          .limit(1)
          .maybeSingle();
      final pos = (res?['position'] as int?) ?? 0;
      return pos + 1;
    } catch (_) {
      return 1;
    }
  }
}

String? _moodFromFlag(dynamic raw) {
  if (raw == null) return 'neutral';
  if (raw == true) return 'good';
  return 'bad';
}
