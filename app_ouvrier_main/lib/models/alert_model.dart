enum AlertSeverity { low, medium, high, critical }

enum AlertType { violation, info, warning }

class AlertModel {
  final int id;
  final int userId;
  final int? violationId; // nullable
  final String title;
  final String message;
  final AlertType alertType;
  final AlertSeverity severity;
  final bool isRead;
  final DateTime createdAt;
  final DateTime? readAt;

  const AlertModel({
    required this.id,
    required this.userId,
    this.violationId,
    required this.title,
    required this.message,
    required this.alertType,
    required this.severity,
    required this.isRead,
    required this.createdAt,
    this.readAt,
  });

  factory AlertModel.fromJson(Map<String, dynamic> json) {
    return AlertModel(
      id: json['id'] as int,
      userId: json['user_id'] as int,
      violationId: json['violation_id'] as int?,
      title: json['title'] as String,
      message: json['message'] as String,
      alertType: AlertType.values.firstWhere(
        (e) => e.name == json['alert_type'],
      ),
      severity: AlertSeverity.values.firstWhere(
        (e) => e.name == json['severity'],
      ),
      isRead: json['is_read'] as bool,
      createdAt: DateTime.parse(json['created_at']),
      readAt: json['read_at'] != null ? DateTime.parse(json['read_at']) : null,
    );
  }

  /// SQLite map (matches `alerts` table)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'violation_id': violationId,
      'title': title,
      'message': message,
      'alert_type': alertType.name, // ← string
      'severity': severity.name, // ← string
      'is_read': isRead ? 1 : 0,
      'created_at': createdAt.millisecondsSinceEpoch,
      'read_at': readAt?.millisecondsSinceEpoch,
    };
  }

  /// Quick copy for mark-as-read
  AlertModel copyWith({bool? isRead, DateTime? readAt}) {
    return AlertModel(
      id: id,
      userId: userId,
      violationId: violationId,
      title: title,
      message: message,
      alertType: alertType,
      severity: severity,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
      readAt: readAt ?? this.readAt,
    );
  }
}
