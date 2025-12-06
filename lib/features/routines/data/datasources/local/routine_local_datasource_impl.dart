import 'package:habit_tracker/core/database/app_database.dart';

import 'routine_local_datasource.dart';

class RoutineLocalDataSourceImpl implements RoutineLocalDataSource {
  RoutineLocalDataSourceImpl(this._db);

  final AppDatabase _db;

  @override
  Future<void> deleteRoutine(String id) {
    return (_db.delete(_db.routines)..where((tbl) => tbl.id.equals(id))).go();
  }

  @override
  Future<List<Routine>> fetchRoutines() {
    return _db.select(_db.routines).get();
  }

  @override
  Future<void> saveRoutine(RoutinesCompanion routine) {
    return _db.into(_db.routines).insertOnConflictUpdate(routine);
  }
}
