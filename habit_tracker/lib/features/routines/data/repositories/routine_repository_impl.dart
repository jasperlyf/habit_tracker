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

  Future<List<RoutineModel>> _readAll() async {
    await _ensureInit();
    final file = _file();
    if (!await file.exists()) return [];
    try {
      final s = await file.readAsString();
      if (s.trim().isEmpty) return [];
      return RoutineModel.listFromJson(s);
    } catch (_) {
      // If parsing fails (legacy/corrupt data), reset to empty.
      return [];
    }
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
  Future<void> updateRoutine(RoutineModel routine) async {
    final list = await _readAll();
    final index = list.indexWhere((r) => r.id == routine.id);
    if (index == -1) return;
    list[index] = routine;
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
