import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/safety_score_model.dart';

/// Re-usable score card used by Dashboard, Analytics, Leaderboard, etc.
/// Supports tap callback & optional shadow.
class ScoreCard extends StatelessWidget {
  final SafetyScoreModel score;
  final VoidCallback? onTap;
  final bool showShadow;

  const ScoreCard({
    super.key,
    required this.score,
    this.onTap,
    this.showShadow = true,
  });

  Color _color(double s) => s > 80
      ? Colors.green
      : s > 50
      ? Colors.orange
      : Colors.red;
  String _label(double s) => s > 80
      ? 'EXCELLENT'
      : s > 50
      ? 'WARNING'
      : 'CRITICAL';

  @override
  Widget build(BuildContext context) {
    final color = _color(score.currentScore);
    final card = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color, width: 2),
        borderRadius: BorderRadius.circular(16),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Column(
        children: [
          Text(
            'Safety Score',
            style: TextStyle(fontSize: 18, color: Colors.grey[700]),
          ),
          const SizedBox(height: 12),
          Text(
            '${score.currentScore.toStringAsFixed(1)}%',
            style: TextStyle(
              fontSize: 56,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _label(score.currentScore),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Last updated: ${DateFormat('MMM dd, yyyy HH:mm').format(score.lastUpdated)}',
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
        ],
      ),
    );

    return onTap == null
        ? card
        : InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: card,
          );
  }
}
