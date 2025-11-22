import 'dart:io';
import 'package:path_provider/path_provider.dart';

// Lightweight local storage initializer. Kept the name `IsarService` so
// existing calls don't need change. This creates the app support directory
// if missing. Actual per-feature repositories will manage their own files
// inside this directory.
class IsarService {
  IsarService._privateConstructor();
  static final IsarService instance = IsarService._privateConstructor();

  bool _initialized = false;
  late final Directory appDir;

  Future<void> init() async {
    if (_initialized) return;
    final dir = await getApplicationSupportDirectory();
    if (!await dir.exists()) await dir.create(recursive: true);
    appDir = dir;
    _initialized = true;
  }

  Future<void> ensureInitialized() => init();
}
