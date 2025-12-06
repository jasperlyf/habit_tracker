abstract class HabitRemoteDataSource {
  Future<void> pushHabit(Map<String, dynamic> habitJson);
  Future<List<Map<String, dynamic>>> pullHabits({required String userId});
}
