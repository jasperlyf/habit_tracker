import 'models/routine_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseRoutineService {
  SupabaseRoutineService({SupabaseClient? client})
      : _client = client ?? _tryGetClient();

  final SupabaseClient? _client;

  static SupabaseClient? _tryGetClient() {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  RoutineModel _fromMap(Map<String, dynamic> map) {
    return RoutineModel(
      id: map['id'].toString(),
      name: (map['title'] ?? map['name'] ?? '').toString(),
      description: map['description']?.toString(),
      createdAt: DateTime.parse(map['created_at'].toString()),
      activities: const [],
    );
  }

  Future<List<RoutineModel>> fetchRoutines() async {
    final client = _client;
    if (client == null) return [];
    final user = client.auth.currentUser;
    if (user == null) return [];
    final res = await client
        .from('routines')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
    return (res as List<dynamic>)
        .map((m) => _fromMap(m as Map<String, dynamic>))
        .toList();
  }

  Future<RoutineModel?> createRoutine({
    required String title,
    String? description,
    String? icon,
  }) async {
    final client = _client;
    if (client == null) return null;
    final user = client.auth.currentUser;
    if (user == null) return null;
    final res = await client.from('routines').insert({
      'user_id': user.id,
      'title': title,
      'description': description,
      'icon': icon,
    }).select().maybeSingle();
    if (res == null) return null;
    return _fromMap(res);
  }

  Future<void> deleteRoutine({
    required String localId,
    required String title,
  }) async {
    final client = _client;
    if (client == null) return;
    final user = client.auth.currentUser;
    if (user == null) return;
    try {
      // Try by id first (UUID). If none removed, fall back to title match.
      final byId = await client
          .from('routines')
          .delete()
          .eq('id', localId)
          .eq('user_id', user.id);
      final countId = (byId as List).length;
      if (countId == 0) {
        await client
            .from('routines')
            .delete()
            .eq('title', title)
            .eq('user_id', user.id);
      }
    } catch (_) {
      // ignore backend delete errors to keep UI responsive
    }
  }

  Future<void> updateRoutine(RoutineModel routine) async {
    final client = _client;
    if (client == null) return;
    final user = client.auth.currentUser;
    if (user == null) return;
    try {
      await client
          .from('routines')
          .update({
            'title': routine.name,
            'description': routine.description,
            'icon': null,
          })
          .eq('id', routine.id)
          .eq('user_id', user.id);
    } catch (_) {
      // ignore
    }
  }

  Future<String?> fetchRoutineTitle(String routineId) async {
    final client = _client;
    if (client == null) return null;
    final user = client.auth.currentUser;
    if (user == null) return null;
    try {
      final res = await client
          .from('routines')
          .select('title')
          .eq('id', routineId)
          .eq('user_id', user.id)
          .maybeSingle();
      return res?['title']?.toString();
    } catch (_) {
      return null;
    }
  }
}
