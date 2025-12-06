import 'package:habit_tracker/core/supabase/supabase_client.dart';
import 'routine_remote_datasource.dart';

class RoutineRemoteDataSourceImpl implements RoutineRemoteDataSource {
  RoutineRemoteDataSourceImpl(this._client);

  final SupabaseClientWrapper _client;

  @override
  Future<List<Map<String, dynamic>>> pullRoutines({
    required String userId,
  }) async {
    final data = await _client.client
        .from('routines')
        .select()
        .eq('user_id', userId);
    return List<Map<String, dynamic>>.from(data as List);
  }

  @override
  Future<void> pushRoutine(Map<String, dynamic> routineJson) async {
    await _client.client.from('routines').upsert(routineJson);
  }
}
