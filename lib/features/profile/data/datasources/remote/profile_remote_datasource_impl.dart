import 'package:habit_tracker/core/supabase/supabase_client.dart';
import 'profile_remote_datasource.dart';

class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  ProfileRemoteDataSourceImpl(this._client);

  final SupabaseClientWrapper _client;

  @override
  Future<Map<String, dynamic>?> fetchProfile(String userId) async {
    final data = await _client.client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (data == null) return null;
    return Map<String, dynamic>.from(data);
  }

  @override
  Future<void> pushProfile(Map<String, dynamic> profileJson) async {
    await _client.client.from('profiles').upsert(profileJson);
  }
}
