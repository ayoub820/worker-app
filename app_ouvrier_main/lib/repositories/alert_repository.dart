import '../core/api/api_client.dart';
import '../core/api/endpoints.dart';
import '../models/alert_model.dart';

class AlertRepository {
  final ApiClient _apiClient;

  AlertRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  /// Fetch paginated alerts
  Future<List<AlertModel>> getAlerts({int skip = 0, int limit = 50}) async {
    final response = await _apiClient.get(
      ApiEndpoints.alerts,
      queryParameters: {'skip': skip, 'limit': limit},
    );

    // accept either [ {...}, {...} ]  OR  { alerts: [ {...}, {...} ] }
    final data = response.data is List
        ? response.data
        : response.data['alerts'];
    if (data == null || data is! List) {
      throw Exception('Invalid alert list format');
    }
    return data.map<AlertModel>((e) => AlertModel.fromJson(e)).toList();
  }

  /// Mark single alert as read
  Future<void> markAlertRead(int alertId) async {
    await _apiClient.post(
      ApiEndpoints.markAlertsRead,
      data: {
        'alert_ids': [alertId],
      },
    );
  }

  /// Mark multiple alerts as read
  Future<void> markAlertsRead(List<int> alertIds) async {
    await _apiClient.post(
      ApiEndpoints.markAlertsRead,
      data: {'alert_ids': alertIds},
    );
  }

  /// Mark **all** alerts as read (user-tap “Clear All”)
  Future<void> markAllRead() async {
    await _apiClient.post(ApiEndpoints.markAllRead);
  }

  /// Unread badge count for app-bar / notifications
  Future<int> getUnreadCount() async {
    final response = await _apiClient.get(ApiEndpoints.unreadCount);
    return response.data['unread_count'] as int;
  }

  /// Delete single alert (swipe-away)
  Future<void> deleteAlert(int alertId) async {
    await _apiClient.delete(ApiEndpoints.deleteAlert(alertId));
  }
}
