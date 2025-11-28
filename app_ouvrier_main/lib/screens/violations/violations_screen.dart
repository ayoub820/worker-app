import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/violation_provider.dart';
import '../../models/violation_model.dart';
import 'package:intl/intl.dart';

class ViolationsScreen extends StatefulWidget {
  const ViolationsScreen({super.key});

  @override
  State<ViolationsScreen> createState() => _ViolationsScreenState();

  static Route<dynamic> route() =>
      MaterialPageRoute(builder: (_) => const ViolationsScreen());
}

class _ViolationsScreenState extends State<ViolationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ViolationProvider>().loadViolations();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Violations'),
        actions: [
          Consumer<ViolationProvider>(
            builder: (_, p, __) => Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Text(
                  '${p.unacknowledgedCount} unacknowledged',
                  style: TextStyle(color: Colors.red[700]),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Consumer<ViolationProvider>(
        builder: (_, provider, __) {
          if (provider.isLoading && provider.violations.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.error != null) {
            return Center(child: Text('Error: ${provider.error}'));
          }
          if (provider.violations.isEmpty) {
            return const Center(child: Text('No violations recorded'));
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: provider.violations.length,
            itemBuilder: (_, i) => _ViolationCard(
              violation: provider.violations[i],
              onAcknowledge: () => _onAcknowledge(provider.violations[i].id),
            ),
          );
        },
      ),
    );
  }

  void _onAcknowledge(int id) =>
      context.read<ViolationProvider>().acknowledgeViolation(id);
}

class _ViolationCard extends StatelessWidget {
  final ViolationModel violation;
  final VoidCallback onAcknowledge;

  const _ViolationCard({required this.violation, required this.onAcknowledge});

  IconData _icon() {
    switch (violation.type) {
      case ViolationType.ppe:
        return Icons.security;
      case ViolationType.posture:
        return Icons.accessibility_new;
    }
  }

  Color _color() {
    switch (violation.severity) {
      case 'critical':
        return Colors.red;
      case 'high':
        return Colors.orange;
      case 'medium':
        return Colors.amber;
      case 'low':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: 2,
      child: ListTile(
        onTap: () => Navigator.pushNamed(
          context,
          '/violation-detail',
          arguments: violation.id,
        ),
        leading: CircleAvatar(
          backgroundColor: _color().withValues(alpha: 0.2),
          child: Icon(_icon(), color: _color()),
        ),
        title: Text(
          '${violation.type.displayName} - ${violation.severity.toUpperCase()}',
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (violation.description != null) Text(violation.description!),
            const SizedBox(height: 4),
            Text(
              DateFormat('MMM dd, HH:mm').format(violation.timestamp),
              style: TextStyle(fontSize: 11, color: Colors.grey[600]),
            ),
          ],
        ),
        trailing: violation.acknowledged
            ? const Icon(Icons.check_circle, color: Colors.green)
            : IconButton(
                icon: const Icon(Icons.check_circle_outline),
                color: Colors.grey,
                onPressed: onAcknowledge,
              ),
      ),
    );
  }
}
