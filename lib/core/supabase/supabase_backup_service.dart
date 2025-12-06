import 'supabase_client.dart';

class SupabaseBackupService {
  SupabaseBackupService(this._client);

  final SupabaseClientWrapper _client;

  Future<void> saveBackup(String path, Map<String, dynamic> payload) async {
    await _client.client.from(path).upsert(payload);
  }
}
