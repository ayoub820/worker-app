import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';
import '../core/api/api_client.dart';
import '../core/auth/token_storage.dart';
import 'dart:convert';
import '../core/api/endpoints.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const String _androidChannelId = 'safety_alerts';
  static const String _androidChannelName = 'Safety Alerts';
  static const String _androidChannelDescription =
      'Real-time safety violation alerts';

  ApiClient? _apiClient;
  TokenStorage? _tokenStorage;

  void injectApiClient(ApiClient apiClient, TokenStorage tokenStorage) {
    _apiClient = apiClient;
    _tokenStorage = tokenStorage;
  }

  Future<String?> getToken() => _firebaseMessaging.getToken();

  Future<void> initialize() async {
    try {
      final settings = await _firebaseMessaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      debugPrint('📱 Notification permission: ${settings.authorizationStatus}');

      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const iosSettings = DarwinInitializationSettings();
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _localNotifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
            alert: true,
            badge: true,
            sound: true,
          );

      final token = await _firebaseMessaging.getToken();
      debugPrint('📱 FCM Token: $token');
      if (token != null && _apiClient != null && _tokenStorage != null) {
        await _sendTokenToBackend(token);
      }

      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
      FirebaseMessaging.onMessageOpenedApp.listen(
        (msg) => _onNotificationOpened(msg.data),
      );
      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );

      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
        if (_apiClient != null && _tokenStorage != null)
          await _sendTokenToBackend(newToken);
      });
    } catch (e, st) {
      debugPrint('❌ NotificationService.initialize error: $e\n$st');
    }
  }

  Future<void> registerToken() async {
    final token = await getToken();
    if (token != null) {
      await _sendTokenToBackend(token);
    }
  }

  // ✔ FIXED: synchronized with AuthRepository / TokenStorage → use employeeId
  Future<void> _sendTokenToBackend(String token) async {
    if (_apiClient == null || _tokenStorage == null) return;

    try {
      final employeeId = await _tokenStorage!.getEmployeeId(); // FIXED
      if (employeeId == null || employeeId.isEmpty) {
        debugPrint('⚠ No employeeId available – skipping FCM upload');
        return;
      }

      final path = ApiEndpoints.employeePushToken(employeeId);

      debugPrint('📤 Uploading FCM token → $path');

      await _apiClient!.put(path, data: {'fcm_token': token});

      debugPrint('✅ FCM token uploaded');
    } catch (e) {
      debugPrint('❌ Error uploading FCM token: $e');
    }
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final title = message.notification?.title ?? 'Safety Alert';
    final body = message.notification?.body ?? '';
    debugPrint('📬 Foreground message: $title');
    await _showLocalNotification(
      title: title,
      body: body,
      payload: _safePayload(message.data),
    );
  }

  Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    final androidDetails = AndroidNotificationDetails(
      _androidChannelId,
      _androidChannelName,
      channelDescription: _androidChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
    );
    const iosDetails = DarwinNotificationDetails();
    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: payload,
    );
  }

  Future<void> showNotification({
    required String title,
    required String body,
  }) async {
    await _showLocalNotification(title: title, body: body);
  }

  void _onNotificationTapped(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null) return;
    try {
      final data = jsonDecode(payload);
      debugPrint('📱 Notification tapped payload: $data');
    } catch (_) {}
  }

  void _onNotificationOpened(Map<String, dynamic> data) {
    if (data.isEmpty) return;
    debugPrint('📱 Notification opened: $data');
  }

  String? _safePayload(Map<String, dynamic> data) {
    if (data.isEmpty) return null;
    return jsonEncode({
      'id': data['id'],
      'title': data['title'],
      'body': data['body'],
    });
  }
}

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('📬 Background message: ${message.notification?.title}');
}
