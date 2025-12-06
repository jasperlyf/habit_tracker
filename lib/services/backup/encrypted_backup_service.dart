import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:habit_tracker/core/database/app_database.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Demonstrates uploading/downloading an encrypted backup blob to Supabase Storage.
class EncryptedBackupService {
  EncryptedBackupService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<void> uploadBackup(String userId, AppDatabase db) async {
    final dir = await getApplicationDocumentsDirectory();
    final dbFile = File('${dir.path}/${db.attachedDatabase.executor.path}');
    if (!await dbFile.exists()) return;

    final bytes = await dbFile.readAsBytes();
    final encrypted = _xor(Uint8List.fromList(bytes));
    await _client.storage
        .from('encrypted_backup')
        .uploadBinary(
          '$userId/blob',
          encrypted,
          fileOptions: const FileOptions(
            contentType: 'application/octet-stream',
          ),
        );
  }

  Future<void> downloadBackup(String userId, AppDatabase db) async {
    final data = await _client.storage
        .from('encrypted_backup')
        .download('$userId/blob');
    final decrypted = _xor(data);
    final dir = await getApplicationDocumentsDirectory();
    final dbFile = File('${dir.path}/${db.attachedDatabase.executor.path}');
    await dbFile.writeAsBytes(decrypted, flush: true);
  }

  Uint8List _xor(Uint8List input) {
    const key = 0xAA;
    final output = Uint8List(input.length);
    for (var i = 0; i < input.length; i++) {
      output[i] = input[i] ^ key;
    }
    return output;
  }
}
