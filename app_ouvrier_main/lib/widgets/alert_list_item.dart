import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/alert_model.dart';

/// Re-usable alert row for lists / cards / sliders.
/// Handles tap, long-press, swipe background, severity colours.
class AlertListItem extends StatelessWidget {
  final AlertModel alert;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool showAvatar; // leading icon
  final bool showTrailing; // read / unread dot
  final EdgeInsetsGeometry padding;
  final BorderRadius? borderRadius;

  const AlertListItem({
    super.key,
    required this.alert,
    this.onTap,
    this.onLongPress,
    this.showAvatar = true,
    this.showTrailing = true,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    this.borderRadius,
  });

  /* ----------------------------- helpers ---------------------------- */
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

  /* ----------------------------- build ---------------------------- */
  @override
  Widget build(BuildContext context) {
    final card = Card(
      margin: padding,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius ?? BorderRadius.circular(12),
      ),
      child: ListTile(
        onTap: onTap,
        onLongPress: onLongPress,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        leading: showAvatar
            ? CircleAvatar(
                backgroundColor: _color().withValues(alpha: 0.2),
                child: Icon(_icon(), color: _color()),
              )
            : null,
        title: Text(
          alert.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: alert.isRead ? FontWeight.normal : FontWeight.bold,
            fontSize: 14,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(alert.message, maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Text(
              DateFormat('MMM dd, HH:mm').format(alert.createdAt),
              style: TextStyle(fontSize: 11, color: Colors.grey[600]),
            ),
          ],
        ),
        trailing: showTrailing
            ? (alert.isRead
                  ? const Icon(Icons.check_circle, color: Colors.grey, size: 16)
                  : const Icon(Icons.circle, color: Colors.red, size: 12))
            : null,
      ),
    );

    // optional outer ink-well for entire card tap
    return onTap == null
        ? card
        : InkWell(
            borderRadius: borderRadius ?? BorderRadius.circular(12),
            onTap: onTap,
            onLongPress: onLongPress,
            child: card,
          );
  }
}
