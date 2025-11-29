import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/alert_provider.dart';
import '../../models/alert_model.dart';
import 'package:intl/intl.dart';

class AlertFeedScreen extends StatefulWidget {
  const AlertFeedScreen({super.key});

  @override
  State<AlertFeedScreen> createState() => _AlertFeedScreenState();

  static Route<dynamic> route() =>
      MaterialPageRoute(builder: (_) => const AlertFeedScreen());
}

class _AlertFeedScreenState extends State<AlertFeedScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AlertProvider>().loadAlerts();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alerts'),
        actions: [
          TextButton.icon(
            onPressed: _onClearAll,
            icon: const Icon(Icons.done_all, color: Colors.white),
            label: const Text(
              'Clear All',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: Consumer<AlertProvider>(
        builder: (_, provider, __) {
          if (provider.isLoading && provider.alerts.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.error != null) {
            return Center(child: Text('Error: ${provider.error}'));
          }
          if (provider.alerts.isEmpty) {
            return const Center(child: Text('No alerts yet'));
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: provider.alerts.length,
            itemBuilder: (_, i) => _AlertCardDismissible(
              alert: provider.alerts[i],
              onTap: () => _onMarkRead(provider.alerts[i].id),
              onDelete: () => _onDelete(i, provider.alerts[i].id),
            ),
          );
        },
      ),
    );
  }

  void _onMarkRead(int id) => context.read<AlertProvider>().markAsRead([id]);
  void _onClearAll() => context.read<AlertProvider>().markAllRead();

  void _onDelete(int index, int id) {
    context.read<AlertProvider>().deleteAlert(id);
  }
}

/// ✅ NEW: Dismissible alert card with swipe-to-delete
class _AlertCardDismissible extends StatelessWidget {
  final AlertModel alert;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _AlertCardDismissible({
    required this.alert,
    required this.onTap,
    required this.onDelete,
  });

  IconData _icon() {
    switch (alert.alertType) {
      case AlertType.violation:
        return Icons.warning_amber;
      case AlertType.warning:
        return Icons.error_outline;
      case AlertType.info:
        return Icons.info_outline;
    }
  }

  Color _color() {
    switch (alert.severity) {
      case AlertSeverity.critical:
        return Colors.red;
      case AlertSeverity.high:
        return Colors.orange;
      case AlertSeverity.medium:
        return Colors.amber;
      case AlertSeverity.low:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(alert.id.toString()),
      direction: DismissDirection.endToStart,
      // ✅ Red background when swiped
      background: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(8),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      // ✅ Confirmation dialog before delete
      confirmDismiss: (direction) async {
        return await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Delete Alert?'),
                content: const Text('This action cannot be undone.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text(
                      'Delete',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
            ) ??
            false;
      },
      // ✅ Perform delete when swiped
      onDismissed: (direction) {
        onDelete();

        // ✅ Show snackbar with undo option
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Alert deleted'),
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      // ✅ Alert card
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        elevation: 2,
        child: ListTile(
          onTap: alert.isRead ? null : onTap,
          leading: CircleAvatar(
            backgroundColor: _color().withOpacity(0.2),
            child: Icon(_icon(), color: _color()),
          ),
          title: Text(
            alert.title,
            style: TextStyle(
              fontWeight: alert.isRead ? FontWeight.normal : FontWeight.bold,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(alert.message),
              const SizedBox(height: 4),
              Text(
                DateFormat('MMM dd, HH:mm').format(alert.createdAt),
                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              ),
            ],
          ),
          trailing: alert.isRead
              ? const Icon(Icons.check_circle, color: Colors.grey)
              : const Icon(Icons.circle, color: Colors.red, size: 12),
        ),
      ),
    );
  }
}
