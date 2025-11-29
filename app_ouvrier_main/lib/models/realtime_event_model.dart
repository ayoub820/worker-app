class ScoreUpdateEvent {
  final double newScore;
  final DateTime timestamp;

  ScoreUpdateEvent({required this.newScore, required this.timestamp});

  factory ScoreUpdateEvent.fromJson(Map<String, dynamic> json) {
    return ScoreUpdateEvent(
      newScore: (json['new_score'] as num?)?.toDouble() ?? 0.0,
      timestamp:
          DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  @override
  String toString() => 'ScoreUpdateEvent(score: $newScore)';
}
