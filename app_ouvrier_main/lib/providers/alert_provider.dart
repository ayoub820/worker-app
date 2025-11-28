import 'package:flutter/foundation.dart';
import '../repositories/alert_repository.dart';
import '../models/alert_model.dart';
import '../services/notification_service.dart';

class AlertProvider with ChangeNotifier {
  final AlertRepository _alertRepo;

  AlertProvider({required AlertRepository alertRepo}) : _alertRepo = alertRepo;

  List<AlertModel> _alerts = [];
  bool _isLoading = false;
  String? _error;
  int _unreadCount = 0;

  List<AlertModel> get alerts => _alerts;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get unreadCount => _unreadCount;

  Future<void> loadAlerts() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _alerts = await _alertRepo.getAlerts(skip: 0, limit: 50);
      await _loadUnreadCount();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // NEW: “Clear All” now DELETES every alert
  Future<void> markAllRead() async {
    for (final a in List.of(_alerts)) {
      await _alertRepo.deleteAlert(a.id); // server delete
    }
    _alerts.clear();
    _unreadCount = 0;
    notifyListeners();
  }

  Future<void> markAsRead(List<int> alertIds) async {
    try {
      await _alertRepo.markAlertsRead(alertIds);

      // Update local list
      for (final id in alertIds) {
        final index = _alerts.indexWhere((a) => a.id == id);
        if (index != -1) {
          _alerts[index] = _alerts[index].copyWith(isRead: true);
        }
      }
      await _loadUnreadCount();
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  /// swipe-to-delete (unchanged)
  Future<void> deleteAlert(int id) async {
    try {
      await _alertRepo.deleteAlert(id);
      _alerts.removeWhere((a) => a.id == id);
      if (!(_alerts.any((a) => a.id == id && !a.isRead))) {
        _unreadCount = _unreadCount > 0 ? _unreadCount - 1 : 0;
      }
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> _loadUnreadCount() async {
    try {
      _unreadCount = await _alertRepo.getUnreadCount();
    } catch (e) {
      debugPrint('Failed to load unread count: $e');
    }
  }

  void addAlert(AlertModel alert) {
    _alerts.insert(0, alert);
    if (!alert.isRead) {
      _unreadCount++;
    }
    notifyListeners();

    // 🔹 NEW: Trigger push-style notification for new alert
    NotificationService().showNotification(
      title: 'Safety Violation Detected!',
      body: alert.title, // replaced alert.description with alert.title
    );
  }
}
