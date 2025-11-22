import 'dart:io';
import 'package:path/path.dart' as p;
import '../../data/models/routine_model.dart';
import 'package:habit_tracker/core/utils/isar_service.dart';
import '../../domain/repositories/routine_repository.dart';

class RoutineRepositoryImpl implements RoutineRepository {
  RoutineRepositoryImpl();

  File _file() =>
      File(p.join(IsarService.instance.appDir.path, 'routines.json'));

  Future<void> _ensureInit() => IsarService.instance.ensureInitialized();

  List<RoutineModel> _seedDefaults() {
    final now = DateTime.now();
    return [
      RoutineModel(
        id: 1,
        name: 'Morning Routine',
        description: 'Start calm and focused.',
        createdAt: now,
      ),
      RoutineModel(
        id: 2,
        name: 'Evening Wind Down',
        description: 'Reflect and unplug.',
        createdAt: now,
      ),
    ];
  }

  Future<List<RoutineModel>> _readAll() async {
    await _ensureInit();
    final file = _file();
    if (!await file.exists()) {
      final seed = _seedDefaults();
      await _writeAll(seed);
      return seed;
    }
    final s = await file.readAsString();
    if (s.trim().isEmpty) {
      final seed = _seedDefaults();
      await _writeAll(seed);
      return seed;
    }
    return RoutineModel.listFromJson(s);
  }

  Future<void> _writeAll(List<RoutineModel> list) async {
    await _ensureInit();
    final file = _file();
    final s = RoutineModel.listToJson(list);
    await file.writeAsString(s, flush: true);
  }

  @override
  Future<void> addRoutine(RoutineModel routine) async {
    final list = await _readAll();
    list.add(routine);
    await _writeAll(list);
  }

  @override
  Future<void> deleteRoutine(int id) async {
    final list = await _readAll();
    list.removeWhere((r) => r.id == id);
    await _writeAll(list);
  }

  @override
  Future<List<RoutineModel>> getRoutines() async {
    return await _readAll();
  }
}
