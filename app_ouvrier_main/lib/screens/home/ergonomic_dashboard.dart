import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/score_provider.dart';
import '../../providers/alert_provider.dart';
import '../../widgets/score_card.dart';
import '../../widgets/violation_chart.dart';
import '../../models/safety_score_model.dart';

class ErgonomicDashboard extends StatefulWidget {
  const ErgonomicDashboard({super.key});

  @override
  State<ErgonomicDashboard> createState() => _ErgonomicDashboardState();
}

class _ErgonomicDashboardState extends State<ErgonomicDashboard> {
  @override
  void initState() {
    super.initState();
    // fetch data once the first frame is rendered
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ScoreProvider>().loadSafetyScore();
      context.read<AlertProvider>().loadAlerts();
    });
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        await context.read<ScoreProvider>().refreshScore();
        await context.read<AlertProvider>().loadAlerts();
      },
      child: Consumer<ScoreProvider>(
        builder: (_, provider, __) {
          if (provider.isLoading && provider.safetyScore == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('Error: ${provider.error}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: provider.loadSafetyScore,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }
          final score = provider.safetyScore;
          if (score == null) return const Center(child: Text('No data'));

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScoreCard(score: score),
                const SizedBox(height: 24),
                ViolationChart(history: score.history),
                const SizedBox(height: 24),
                _QuickStats(score: score),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}

/* --------------  _QuickStats remains untouched -------------- */
class _QuickStats extends StatelessWidget {
  final SafetyScoreModel score;
  const _QuickStats({required this.score});

  Widget _stat(String label, String val, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              val,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(fontSize: 12, color: Colors.grey[700]),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _stat(
          'Total',
          score.totalViolations.toString(),
          Icons.warning,
          Colors.red,
        ),
        const SizedBox(width: 12),
        _stat(
          'PPE',
          score.ppeViolations.toString(),
          Icons.security,
          Colors.red.shade700,
        ),
        const SizedBox(width: 12),
        _stat(
          'Posture',
          score.postureViolations.toString(),
          Icons.accessibility_new,
          Colors.orange,
        ),
      ],
    );
  }
}
