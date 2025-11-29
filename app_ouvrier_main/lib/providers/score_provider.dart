import 'package:flutter/foundation.dart';
import '../repositories/score_repository.dart';
import '../services/websocket_service.dart';
import '../models/safety_score_model.dart';
import '../models/realtime_event_model.dart';
import 'dart:async';

class ScoreProvider with ChangeNotifier {
  final ScoreRepository _scoreRepo;
  final WebSocketService _wsService;

  ScoreProvider({
    required ScoreRepository scoreRepo,
    required WebSocketService wsService,
  }) : _scoreRepo = scoreRepo,
       _wsService = wsService {
    _listenToRealtimeUpdates();
  }

  SafetyScoreModel? _safetyScore;
  bool _isLoading = false;
  String? _error;
  StreamSubscription? _scoreSubscription;

  SafetyScoreModel? get safetyScore => _safetyScore;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// ✅ Listen to WebSocket score updates in real-time
  void _listenToRealtimeUpdates() {
    debugPrint('📊 [ScoreProvider] Listening to real-time updates...');

    _scoreSubscription = _wsService.scoreUpdateStream.listen(
      (scoreUpdate) {
        debugPrint(
          '📊 [ScoreProvider] Real-time score update: ${scoreUpdate.newScore}',
        );

        if (_safetyScore != null) {
          // ✅ Update score immediately
          _safetyScore = _safetyScore!.copyWith(
            currentScore: scoreUpdate.newScore,
            lastUpdated: scoreUpdate.timestamp,
          );
          debugPrint(
            '✅ [ScoreProvider] Score updated to: ${_safetyScore?.currentScore}',
          );
          notifyListeners(); // ✅ Rebuild UI
        }
      },
      onError: (error) {
        debugPrint('❌ [ScoreProvider] Stream error: $error');
      },
    );
  }

  Future<void> loadSafetyScore() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _safetyScore = await _scoreRepo.getCurrentScore();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshScore() async {
    await loadSafetyScore();
  }

  void updateScore(SafetyScoreModel newScore) {
    _safetyScore = newScore;
    notifyListeners();
  }

  @override
  void dispose() {
    _scoreSubscription?.cancel();
    super.dispose();
  }
}
