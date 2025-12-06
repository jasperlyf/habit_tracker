import 'supabase_client.dart';

class SupabaseSyncService {
  SupabaseSyncService(this._client);

  final SupabaseClientWrapper _client;

  Future<void> syncTable(String table, List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return;
    await _client.client.from(table).upsert(rows);
  }
}
