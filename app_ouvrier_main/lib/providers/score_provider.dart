import 'package:flutter/foundation.dart';
import '../repositories/score_repository.dart';
import '../models/safety_score_model.dart';

class ScoreProvider with ChangeNotifier {
  final ScoreRepository _scoreRepo;

  ScoreProvider({required ScoreRepository scoreRepo}) : _scoreRepo = scoreRepo;

  SafetyScoreModel? _safetyScore;
  bool _isLoading = false;
  String? _error;

  SafetyScoreModel? get safetyScore => _safetyScore;
  bool get isLoading => _isLoading;
  String? get error => _error;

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
}
