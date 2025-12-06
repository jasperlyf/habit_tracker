abstract class RoutineRemoteDataSource {
  Future<void> pushRoutine(Map<String, dynamic> routineJson);
  Future<List<Map<String, dynamic>>> pullRoutines({required String userId});
}
