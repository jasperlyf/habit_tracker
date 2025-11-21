import 'dart:io';
import 'package:path/path.dart' as p;
import '../../data/models/routine_model.dart';
import 'package:habit_tracker/core/utils/isar_service.dart';
import '../../domain/repositories/routine_repository.dart';

class RoutineRepositoryImpl implements RoutineRepository {
  RoutineRepositoryImpl();

  File _file() =>
      File(p.join(IsarService.instance.appDir.path, 'routines.json'));

  Future<List<RoutineModel>> _readAll() async {
    final file = _file();
    if (!await file.exists()) return [];
    final s = await file.readAsString();
    if (s.trim().isEmpty) return [];
    return RoutineModel.listFromJson(s);
  }

  Future<void> _writeAll(List<RoutineModel> list) async {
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
