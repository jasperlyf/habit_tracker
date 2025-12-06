import 'package:habit_tracker/core/database/app_database.dart';

abstract class RoutineLocalDataSource {
  Future<List<Routine>> fetchRoutines();
  Future<void> saveRoutine(RoutinesCompanion routine);
  Future<void> deleteRoutine(String id);
}
