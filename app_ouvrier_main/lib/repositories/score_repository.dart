import '../core/api/api_client.dart';
import '../core/api/endpoints.dart';
import '../models/safety_score_model.dart';

class ScoreRepository {
  final ApiClient _apiClient;

  ScoreRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  Future<SafetyScoreModel> getCurrentScore() async {
    final response = await _apiClient.get(ApiEndpoints.currentScore);
    return SafetyScoreModel.fromJson(response.data);
  }

  Future<List<ViolationHistoryPoint>> getScoreHistory(int days) async {
    final response = await _apiClient.get(ApiEndpoints.scoreHistory(days));
    return (response.data['history'] as List)
        .map((e) => ViolationHistoryPoint.fromJson(e))
        .toList();
  }

  Future<Map<String, dynamic>> getLeaderboard({int limit = 10}) async {
    final response = await _apiClient.get(
      ApiEndpoints.leaderboard,
      queryParameters: {'limit': limit},
    );
    return response.data;
  }
}
