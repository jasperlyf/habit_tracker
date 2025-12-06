import 'dart:convert';

import 'package:drift/drift.dart';

import '../app_database.dart';

class RoutineDao {
  RoutineDao(this._db);

  final AppDatabase _db;

  Future<List<Routine>> fetchRoutines() => _db.select(_db.routines).get();

  Stream<List<Routine>> watchRoutines() => _db.select(_db.routines).watch();

  Future<void> upsertRoutine(RoutinesCompanion routine) async {
    await _db.into(_db.routines).insertOnConflictUpdate(routine);
  }

  Future<void> deleteRoutine(String id) async {
    await (_db.delete(_db.routines)..where((tbl) => tbl.id.equals(id))).go();
    await (_db.delete(_db.routineTasks)..where((t) => t.routineId.equals(id))).go();
  }

  Future<List<RoutineTask>> tasksForRoutine(String routineId) {
    return (_db.select(_db.routineTasks)
          ..where((tbl) => tbl.routineId.equals(routineId))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();
  }

  Future<void> saveTask({
    required String id,
    required String routineId,
    required Map<String, dynamic> payload,
    required int createdAt,
  }) async {
    await _db.into(_db.routineTasks).insertOnConflictUpdate(
          RoutineTasksCompanion(
            id: Value(id),
            routineId: Value(routineId),
            payload: Value(jsonEncode(payload)),
            createdAt: Value(createdAt),
          ),
        );
  }

  Future<void> deleteTask(String taskId) async {
    await (_db.delete(_db.routineTasks)..where((t) => t.id.equals(taskId))).go();
  }

  Map<String, dynamic> decodePayload(RoutineTask task) =>
      Map<String, dynamic>.from(
        jsonDecode(task.payload) as Map<String, dynamic>,
      );
}
