import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:flutter/foundation.dart';
import '../core/api/endpoints.dart';
import '../models/alert_model.dart';

class WebSocketService {
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  final _alertStreamCtrl = StreamController<AlertModel>.broadcast();
  String? _currentUserId;
  Timer? _reconnectTimer;

  Stream<AlertModel> get alertStream => _alertStreamCtrl.stream;
  bool _isConnected = false;
  bool get isConnected => _isConnected;

  Future<void> connect(String userId) async {
    _currentUserId = userId;
    if (_isConnected) return;
    try {
      final base = ApiEndpoints.baseUrl.replaceFirst('http://', 'ws://');
      final wsUrl = '$base/ws/$userId';
      debugPrint('🔌 WebSocket connect: $wsUrl');
      _channel = WebSocketChannel.connect(Uri.parse(wsUrl));
      _subscription = _channel!.stream.listen(
        (msg) {
          final map = jsonDecode(msg) as Map<String, dynamic>;
          if (map['event'] == 'new_alert' && map['data'] != null) {
            final raw = map['data'] as Map<String, dynamic>;
            raw['alert_type'] = raw['alert_type'].toString().split('.').last;
            raw['severity'] = raw['severity'].toString().split('.').last;

            final alert = AlertModel.fromJson(raw);
            _alertStreamCtrl.add(alert);
          }
        },
        onError: (e) {
          debugPrint('❌ WebSocket error: $e');
          _isConnected = false;
          _scheduleReconnect();
        },
        onDone: () {
          debugPrint('👋 WebSocket closed');
          _isConnected = false;
          _scheduleReconnect();
        },
      );
      _isConnected = true;
    } catch (e) {
      debugPrint('❌ WebSocket connect failed: $e');
      _isConnected = false;
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_reconnectTimer != null) return;
    _reconnectTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      if (_isConnected) {
        _reconnectTimer?.cancel();
        _reconnectTimer = null;
        return;
      }
      if (_currentUserId != null) {
        debugPrint('♻️ Attempting WebSocket reconnect...');
        await connect(_currentUserId!);
      }
    });
  }

  void disconnect() {
    _subscription?.cancel();
    _channel?.sink.close();
    _isConnected = false;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  void dispose() {
    disconnect();
    _alertStreamCtrl.close();
  }
}
