// lib/repositories/alert_repository.dart
import '../core/api/api_client.dart';
import '../core/api/endpoints.dart';
import '../models/alert_model.dart';

class AlertRepository {
  final ApiClient _apiClient;

  AlertRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  /// ✅ Fetch alerts from backend
  Future<List<AlertModel>> getAlerts({int skip = 0, int limit = 50}) async {
    try {
      final response = await _apiClient.get(
        '${ApiEndpoints.alerts}?skip=$skip&limit=$limit',
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = response.data as List<dynamic>;
        return data
            .map((json) => AlertModel.fromJson(json as Map<String, dynamic>))
            .toList();
      }
      throw Exception('Failed to fetch alerts: ${response.statusCode}');
    } catch (e) {
      print('❌ [AlertRepository] Fetch alerts error: $e');
      rethrow;
    }
  }

  /// ✅ Get unread count
  Future<int> getUnreadCount() async {
    try {
      final response = await _apiClient.get(ApiEndpoints.unreadCount);

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        return (data['unread_count'] as int?) ?? 0;
      }
      return 0;
    } catch (e) {
      print('❌ [AlertRepository] Unread count error: $e');
      return 0;
    }
  }

  /// ✅ Mark alerts as read
  Future<void> markAlertsRead(List<int> alertIds) async {
    try {
      print('📌 [AlertRepository] Marking ${alertIds.length} alerts as read');

      await _apiClient.post(
        ApiEndpoints.markAlertsRead,
        data: {'alert_ids': alertIds},
      );

      print('✅ [AlertRepository] Alerts marked as read');
    } catch (e) {
      print('❌ [AlertRepository] Mark read error: $e');
      rethrow;
    }
  }

  /// ✅ Mark all alerts as read
  Future<void> markAllRead() async {
    try {
      print('📌 [AlertRepository] Marking all alerts as read');

      await _apiClient.post(ApiEndpoints.markAllRead);

      print('✅ [AlertRepository] All alerts marked as read');
    } catch (e) {
      print('❌ [AlertRepository] Mark all read error: $e');
      rethrow;
    }
  }

  /// ✅ DELETE ALERT - THIS WAS MISSING
  Future<void> deleteAlert(int alertId) async {
    try {
      print('🗑️ [AlertRepository] Deleting alert $alertId');

      final response = await _apiClient.delete(
        ApiEndpoints.deleteAlert(alertId),
      );

      if (response.statusCode == 200) {
        print('✅ [AlertRepository] Alert $alertId deleted successfully');
      } else {
        throw Exception('Failed to delete alert: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ [AlertRepository] Delete alert error: $e');
      rethrow;
    }
  }
}
