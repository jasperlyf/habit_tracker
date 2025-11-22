import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:habit_tracker/core/utils/isar_service.dart';

/// Simple persistent identity store (file-based) to keep onboarding state.
class IdentityStore {
  IdentityStore._();
  static final IdentityStore instance = IdentityStore._();

  String? identityStatement;
  List<String> traits = const [];

  File _file() =>
      File(p.join(IsarService.instance.appDir.path, 'identity.json'));

  bool get hasProfile =>
      identityStatement != null && identityStatement!.trim().isNotEmpty;

  Future<void> load() async {
    try {
      await IsarService.instance.ensureInitialized();
      final file = _file();
      if (!await file.exists()) return;
      final content = await file.readAsString();
      if (content.trim().isEmpty) return;
      final data = json.decode(content) as Map<String, dynamic>;
      identityStatement = data['statement'] as String?;
      final t = data['traits'];
      if (t is List) {
        traits = t.whereType<String>().toList(growable: false);
      }
    } catch (_) {
      // ignore corrupt file
    }
  }

  Future<void> save({
    required String statement,
    required List<String> selectedTraits,
  }) async {
    identityStatement = statement.trim();
    traits = List.unmodifiable(selectedTraits);
    await IsarService.instance.ensureInitialized();
    final file = _file();
    final payload = json.encode({
      'statement': identityStatement,
      'traits': traits,
    });
    await file.writeAsString(payload, flush: true);
  }

  Future<void> clear() async {
    identityStatement = null;
    traits = const [];
    try {
      await IsarService.instance.ensureInitialized();
      final file = _file();
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // ignore
    }
  }
}
