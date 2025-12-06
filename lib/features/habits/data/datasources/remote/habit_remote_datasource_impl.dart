import 'package:habit_tracker/core/supabase/supabase_client.dart';
import 'habit_remote_datasource.dart';

class HabitRemoteDataSourceImpl implements HabitRemoteDataSource {
  HabitRemoteDataSourceImpl(this._client);

  final SupabaseClientWrapper _client;

  @override
  Future<void> pushHabit(Map<String, dynamic> habitJson) async {
    await _client.client.from('habits').upsert(habitJson);
  }

  @override
  Future<List<Map<String, dynamic>>> pullHabits({
    required String userId,
  }) async {
    final data = await _client.client
        .from('habits')
        .select()
        .eq('user_id', userId);
    return List<Map<String, dynamic>>.from(data as List);
  }
}
