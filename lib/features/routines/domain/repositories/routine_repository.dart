import '../../data/models/routine_model.dart';

abstract class RoutineRepository {
  Future<List<RoutineModel>> getRoutines();
  Future<void> addRoutine(RoutineModel routine);
  Future<void> updateRoutine(RoutineModel routine);
  Future<void> deleteRoutine(String id);
}
