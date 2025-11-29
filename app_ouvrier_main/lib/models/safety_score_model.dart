enum ScoreLevel {
  excellent, // Green > 80
  warning, // Yellow > 50
  critical; // Red < 50

  static ScoreLevel fromScore(double score) {
    if (score > 80) return ScoreLevel.excellent;
    if (score > 50) return ScoreLevel.warning;
    return ScoreLevel.critical;
  }
}

class SafetyScoreModel {
  final double currentScore;
  final int totalViolations;
  final int ppeViolations;
  final int postureViolations;
  final DateTime lastUpdated;
  final List<ViolationHistoryPoint> history;

  SafetyScoreModel({
    required this.currentScore,
    required this.totalViolations,
    required this.ppeViolations,
    required this.postureViolations,
    required this.lastUpdated,
    required this.history,
  });

  ScoreLevel get level => ScoreLevel.fromScore(currentScore);

  factory SafetyScoreModel.fromJson(Map<String, dynamic> json) {
    return SafetyScoreModel(
      currentScore: (json['current_score'] as num).toDouble(),
      totalViolations: json['total_violations'] as int,
      ppeViolations: json['ppe_violations'] as int,
      postureViolations: json['posture_violations'] as int,
      lastUpdated: DateTime.parse(json['last_updated']),
      history: (json['history'] as List)
          .map((e) => ViolationHistoryPoint.fromJson(e))
          .toList(),
    );
  }

  /// SQLite map (history omitted – only current row is cached)
  Map<String, dynamic> toMap() {
    return {
      'current_score': currentScore,
      'total_violations': totalViolations,
      'ppe_violations': ppeViolations,
      'posture_violations': postureViolations,
      'last_updated': lastUpdated.millisecondsSinceEpoch,
    };
  }

  /// ✅ NEW: Quick copy for real-time score updates
  SafetyScoreModel copyWith({
    double? currentScore,
    int? totalViolations,
    int? ppeViolations,
    int? postureViolations,
    DateTime? lastUpdated,
    List<ViolationHistoryPoint>? history,
  }) {
    return SafetyScoreModel(
      currentScore: currentScore ?? this.currentScore,
      totalViolations: totalViolations ?? this.totalViolations,
      ppeViolations: ppeViolations ?? this.ppeViolations,
      postureViolations: postureViolations ?? this.postureViolations,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      history: history ?? this.history,
    );
  }
}

class ViolationHistoryPoint {
  final DateTime date;
  final int ppeViolations;
  final int postureViolations;

  ViolationHistoryPoint({
    required this.date,
    required this.ppeViolations,
    required this.postureViolations,
  });

  int get totalViolations => ppeViolations + postureViolations;

  factory ViolationHistoryPoint.fromJson(Map<String, dynamic> json) {
    return ViolationHistoryPoint(
      date: DateTime.parse(json['date']),
      ppeViolations: json['ppe_violations'] as int,
      postureViolations: json['posture_violations'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'date': date.toIso8601String(),
      'ppe_violations': ppeViolations,
      'posture_violations': postureViolations,
    };
  }
}
