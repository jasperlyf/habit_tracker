abstract class ProfileRemoteDataSource {
  Future<Map<String, dynamic>?> fetchProfile(String userId);
  Future<void> pushProfile(Map<String, dynamic> profileJson);
}
