import '../core/api/api_client.dart';
import '../core/api/endpoints.dart';
import '../models/sync_response_model.dart';

class SyncRepository {
  final ApiClient _apiClient;

  SyncRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  /// Step 1: full initial dump after login
  Future<InitialSyncResponse> getInitialSync() async {
    final response = await _apiClient.get(ApiEndpoints.initialSync);
    return InitialSyncResponse.fromJson(response.data);
  }

  /// Step 2: delta changes since last sync
  Future<DeltaSyncResponse> getDeltaSync(DateTime lastSync) async {
    final response = await _apiClient.post(
      ApiEndpoints.deltaSync,
      data: {'last_sync': lastSync.toIso8601String()},
    );
    return DeltaSyncResponse.fromJson(response.data);
  }
}