import '../core/api/api_client.dart';
import '../core/api/endpoints.dart';
import '../models/violation_model.dart';

class ViolationRepository {
  final ApiClient _apiClient;

  ViolationRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  Future<List<ViolationModel>> getViolations({
    int skip = 0,
    int limit = 50,
  }) async {
    final response = await _apiClient.get(
      ApiEndpoints.violations,
      queryParameters: {'skip': skip, 'limit': limit},
    );
    return (response.data as List)
        .map((e) => ViolationModel.fromJson(e))
        .toList();
  }

  Future<ViolationModel> getViolationDetail(int violationId) async {
    final response = await _apiClient.get(
      ApiEndpoints.violationDetail(violationId),
    );
    return ViolationModel.fromJson(response.data);
  }

  Future<void> acknowledgeViolation(int violationId) async {
    await _apiClient.post(
      ApiEndpoints.acknowledgeViolation,
      data: {'violation_id': violationId},
    );
  }

  Future<int> getUnacknowledgedCount() async {
    final response = await _apiClient.get(ApiEndpoints.unacknowledgedCount);
    return response.data['unacknowledged_count'];
  }

  Future<Map<String, dynamic>> getStatistics() async {
    final response = await _apiClient.get(ApiEndpoints.violationStats);
    return response.data;
  }
}
