import 'package:habit_tracker/core/supabase/supabase_client.dart';
import 'progress_remote_datasource.dart';

class ProgressRemoteDataSourceImpl implements ProgressRemoteDataSource {
  ProgressRemoteDataSourceImpl(this._client);

  final SupabaseClientWrapper _client;

  @override
  Future<void> pushStats(List<Map<String, dynamic>> stats) async {
    if (stats.isEmpty) return;
    await _client.client.from('history').upsert(stats);
  }
}
