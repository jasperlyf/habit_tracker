import 'package:habit_tracker/core/database/app_database.dart' as db;
import 'package:habit_tracker/core/database/app_database.dart';
import 'package:habit_tracker/core/database/daos/routine_dao.dart';
import 'package:habit_tracker/features/routines/data/models/routine_model.dart';
import 'package:habit_tracker/features/routines/domain/repositories/routine_repository.dart';

class RoutineRepositoryImpl implements RoutineRepository {
  RoutineRepositoryImpl(this._dao);

  final RoutineDao _dao;

  @override
  Future<void> addRoutine(RoutineModel routine) async {
    await _dao.upsertRoutine(_toCompanion(routine));
    await _persistTasks(routine);
  }

  @override
  Future<void> deleteRoutine(String id) => _dao.deleteRoutine(id);

  @override
  Future<List<RoutineModel>> getRoutines() async {
    final routines = await _dao.fetchRoutines();
    return Future.wait(routines.map(_hydrateRoutine));
  }

  @override
  Future<void> updateRoutine(RoutineModel routine) async {
    await _dao.upsertRoutine(_toCompanion(routine));
    await _persistTasks(routine);
  }

  Future<void> _persistTasks(RoutineModel routine) async {
    final existing = await _dao.tasksForRoutine(routine.id);
    for (final task in existing) {
      await _dao.deleteTask(task.id);
    }
    for (final task in routine.activities) {
      final payload = Map<String, dynamic>.from(task);
      await _dao.saveTask(
        id: (task['id'] as String?) ?? _uuid(),
        routineId: routine.id,
        payload: payload,
        createdAt: (task['created_at'] as int?) ?? _now(),
      );
    }
  }

  Future<RoutineModel> _hydrateRoutine(db.Routine row) async {
    final tasks = await _dao.tasksForRoutine(row.id);
    return RoutineModel(
      id: row.id,
      name: row.title,
      description: row.description,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt),
      activities:
          tasks.map((task) => _dao.decodePayload(task)).toList(growable: false),
    );
  }

  RoutinesCompanion _toCompanion(RoutineModel routine) => RoutinesCompanion(
        id: Value(routine.id),
        title: Value(routine.name),
        description: Value(routine.description),
        createdAt: Value(routine.createdAt.millisecondsSinceEpoch),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      );

  String _uuid() => DateTime.now().microsecondsSinceEpoch.toString();
  int _now() => DateTime.now().millisecondsSinceEpoch;
}
