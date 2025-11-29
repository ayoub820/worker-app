// lib/services/notification_service.dart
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
    print('✅ [NotificationService] ApiClient injected');
  }

  Future<String?> getToken() async {
    try {
      final token = await _firebaseMessaging.getToken();
      print(
        '📱 [NotificationService] FCM Token: ${token?.substring(0, 20)}...',
      );
      return token;
    } catch (e) {
      print('❌ [NotificationService] Error getting FCM token: $e');
      return null;
    }
  }

  /* ----------------------------------------------------------
   *  INITIALIZE - called once after login/signup
   * ---------------------------------------------------------- */
  Future<void> initialize() async {
    try {
      print('🔔 [NotificationService] Initializing...');

      // Request permissions
      final settings = await _firebaseMessaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      print(
        '🔔 [NotificationService] Permission status: ${settings.authorizationStatus}',
      );

      // Setup local notifications (Android)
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

      // Foreground notification settings
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
            alert: true,
            badge: true,
            sound: true,
          );

      // Listen to foreground messages
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // Listen to background message tap
      FirebaseMessaging.onMessageOpenedApp.listen(
        (msg) => _onNotificationOpened(msg.data),
      );

      // Background message handler
      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );

      // ✅ Listen to token refresh
      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
        print('🔄 [NotificationService] FCM token refreshed');
        // Optional: re-register if token changes
      });

      print('✅ [NotificationService] Initialization complete');
    } catch (e, st) {
      print('❌ [NotificationService] Initialize error: $e\n$st');
    }
  }

  /* ----------------------------------------------------------
   *  SEND FCM TOKEN TO BACKEND
   * ---------------------------------------------------------- */
  Future<void> registerTokenWithId(String employeeId) async {
    final token = await getToken();
    if (token != null) {
      await _sendTokenToBackend(token, employeeId: employeeId);
    }
  }

  Future<void> registerToken() async {
    final token = await getToken();
    if (token != null) {
      await _sendTokenToBackend(token);
    }
  }

  /// ✅ Sends FCM token to backend for storage
  Future<void> _sendTokenToBackend(String token, {String? employeeId}) async {
    if (_apiClient == null) {
      print('❌ [NotificationService] ApiClient not initialized');
      return;
    }

    // Get employee ID from storage if not provided
    final id = employeeId ?? await _tokenStorage?.getEmployeeId();

    if (id == null || id.isEmpty) {
      print(
        '❌ [NotificationService] CRITICAL: No employeeId – FCM token NOT registered',
      );
      return;
    }

    final path = ApiEndpoints.employeeFcmToken(id);
    print(
      '📤 [NotificationService] Uploading FCM token → $path (${token.substring(0, 20)}...)',
    );

    try {
      final response = await _apiClient!.put(
        path,
        data: {'device_token': token, 'platform': 'android'},
      );

      if (response.statusCode == 200) {
        print('✅ [NotificationService] FCM token registered for emp_id: $id');
      } else {
        print(
          '⚠️  [NotificationService] FCM upload returned status: ${response.statusCode}',
        );
      }
    } catch (e, st) {
      print('❌ [NotificationService] FCM token upload failed: $e\n$st');
      // Don't rethrow - notification is non-critical
    }
  }

  /* ----------------------------------------------------------
   *  HANDLE FOREGROUND MESSAGE
   * ---------------------------------------------------------- */
  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final title = message.notification?.title ?? 'Safety Alert';
    final body = message.notification?.body ?? '';

    print('🔔 [NotificationService] Foreground message: $title');

    await _showLocalNotification(
      title: title,
      body: body,
      payload: _safePayload(message.data),
    );
  }

  /* ----------------------------------------------------------
   *  SHOW LOCAL NOTIFICATION
   * ---------------------------------------------------------- */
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

  /* ----------------------------------------------------------
   *  PUBLIC: Show notification manually
   * ---------------------------------------------------------- */
  Future<void> showNotification({
    required String title,
    required String body,
  }) async {
    print('🔔 [NotificationService] Showing notification: $title');
    await _showLocalNotification(title: title, body: body);
  }

  /* ----------------------------------------------------------
   *  NOTIFICATION TAPPED (foreground)
   * ---------------------------------------------------------- */
  void _onNotificationTapped(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null) return;

    try {
      final data = jsonDecode(payload);
      print('📌 [NotificationService] Notification tapped: $data');
      // TODO: Navigate to alert detail screen
    } catch (_) {}
  }

  /* ----------------------------------------------------------
   *  NOTIFICATION OPENED (background -> foreground)
   * ---------------------------------------------------------- */
  void _onNotificationOpened(Map<String, dynamic> data) {
    if (data.isEmpty) return;
    print('📌 [NotificationService] Notification opened: $data');
    // TODO: Navigate to alert detail screen
  }

  /* ----------------------------------------------------------
   *  SAFE PAYLOAD (for local notification)
   * ---------------------------------------------------------- */
  String? _safePayload(Map<String, dynamic> data) {
    if (data.isEmpty) return null;
    try {
      return jsonEncode({
        'id': data['id'],
        'title': data['title'],
        'body': data['body'],
      });
    } catch (_) {
      return null;
    }
  }

  /* ----------------------------------------------------------
   *  CLEANUP
   * ---------------------------------------------------------- */
  void dispose() {
    print('🧹 [NotificationService] Disposing...');
    // Clean up resources if needed
  }
}

/* ----------------------------------------------------------
 *  BACKGROUND MESSAGE HANDLER
 * ---------------------------------------------------------- */
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print(
    '🔔 [NotificationService] Background message: ${message.notification?.title}',
  );
  // Show notification
  await _showBackgroundNotification(message);
}

Future<void> _showBackgroundNotification(RemoteMessage message) async {
  final androidPlugin = FlutterLocalNotificationsPlugin();

  const androidDetails = AndroidNotificationDetails(
    'safety_alerts',
    'Safety Alerts',
    channelDescription: 'Real-time safety violation alerts',
    importance: Importance.high,
    priority: Priority.high,
  );

  const iosDetails = DarwinNotificationDetails();

  const details = NotificationDetails(android: androidDetails, iOS: iosDetails);

  await androidPlugin.show(
    DateTime.now().millisecondsSinceEpoch ~/ 1000,
    message.notification?.title ?? 'Alert',
    message.notification?.body ?? '',
    details,
  );
}
