import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Simple persistent identity store (file-based) to keep onboarding state.
/// Uses the app support directory without relying on Isar.
class IdentityStore {
  IdentityStore._();
  static final IdentityStore instance = IdentityStore._();

  String? identityStatement;
  List<String> traits = const [];

  Directory? _appDir;

  Future<Directory> _ensureDir() async {
    if (_appDir != null) return _appDir!;
    final dir = await getApplicationSupportDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _appDir = dir;
    return dir;
  }

  Future<File> _file() async {
    final dir = await _ensureDir();
    return File(p.join(dir.path, 'identity.json'));
  }

  bool get hasProfile =>
      identityStatement != null && identityStatement!.trim().isNotEmpty;

  Future<void> load() async {
    try {
      final file = await _file();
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
    final file = await _file();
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
      final file = await _file();
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // ignore
    }
  }
}
