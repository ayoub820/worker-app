import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:flutter/foundation.dart';
import '../core/api/endpoints.dart';
import '../models/alert_model.dart';
import '../models/realtime_event_model.dart';

class WebSocketService {
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;

  // ✅ Existing alert stream
  final _alertStreamCtrl = StreamController<AlertModel>.broadcast();

  // ✅ NEW: Score update stream
  final _scoreUpdateCtrl = StreamController<ScoreUpdateEvent>.broadcast();

  String? _currentUserId;
  Timer? _reconnectTimer;

  // ✅ Existing alert stream
  Stream<AlertModel> get alertStream => _alertStreamCtrl.stream;

  // ✅ NEW: Score updates stream
  Stream<ScoreUpdateEvent> get scoreUpdateStream => _scoreUpdateCtrl.stream;

  bool _isConnected = false;
  bool get isConnected => _isConnected;

  Future<void> connect(String userId) async {
    _currentUserId = userId;
    if (_isConnected) return;
    try {
      final base = ApiEndpoints.baseUrl.replaceFirst('http://', 'ws://');
      final wsUrl = '$base/ws/$userId';
      debugPrint('🔌 [WebSocket] Connecting to: $wsUrl');

      _channel = WebSocketChannel.connect(Uri.parse(wsUrl));

      _subscription = _channel!.stream.listen(
        (msg) {
          _handleMessage(msg);
        },
        onError: (e) {
          debugPrint('❌ [WebSocket] Error: $e');
          _isConnected = false;
          _scheduleReconnect();
        },
        onDone: () {
          debugPrint('🔌 [WebSocket] Connection closed');
          _isConnected = false;
          _scheduleReconnect();
        },
      );

      _isConnected = true;
      debugPrint('✅ [WebSocket] Connected for user: $userId');
    } catch (e) {
      debugPrint('❌ [WebSocket] Connection failed: $e');
      _isConnected = false;
      _scheduleReconnect();
    }
  }

  /// ✅ Handle incoming WebSocket messages
  void _handleMessage(dynamic msg) {
    try {
      final map = jsonDecode(msg) as Map<String, dynamic>;
      final event = map['event'] as String?;
      final data = map['data'] as Map<String, dynamic>?;

      debugPrint('📨 [WebSocket] Received event: $event');

      // ✅ Handle alerts (existing)
      if (event == 'new_alert' && data != null) {
        try {
          final raw = data;
          raw['alert_type'] = raw['alert_type'].toString().split('.').last;
          raw['severity'] = raw['severity'].toString().split('.').last;

          final alert = AlertModel.fromJson(raw);
          debugPrint('🚨 [WebSocket] New Alert: ${alert.title}');
          _alertStreamCtrl.add(alert);
        } catch (e) {
          debugPrint('❌ [WebSocket] Alert parse error: $e');
        }
      }
      // ✅ NEW: Handle score updates
      else if (event == 'score_update' && data != null) {
        try {
          final scoreUpdate = ScoreUpdateEvent.fromJson(data);
          debugPrint('📊 [WebSocket] Score Update: ${scoreUpdate.newScore}');
          _scoreUpdateCtrl.add(scoreUpdate);
        } catch (e) {
          debugPrint('❌ [WebSocket] Score update parse error: $e');
        }
      }
    } catch (e) {
      debugPrint('❌ [WebSocket] Message parse error: $e');
    }
  }

  void _scheduleReconnect() {
    if (_reconnectTimer != null) return;
    debugPrint('⏱️ [WebSocket] Scheduling reconnect in 5 seconds...');

    _reconnectTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      if (_isConnected) {
        _reconnectTimer?.cancel();
        _reconnectTimer = null;
        return;
      }
      if (_currentUserId != null) {
        debugPrint('♻️ [WebSocket] Attempting reconnect...');
        await connect(_currentUserId!);
      }
    });
  }

  void disconnect() {
    debugPrint('🔌 [WebSocket] Disconnecting...');
    _subscription?.cancel();
    _channel?.sink.close();
    _isConnected = false;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  void dispose() {
    disconnect();
    _alertStreamCtrl.close();
    _scoreUpdateCtrl.close();
  }
}
