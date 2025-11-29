enum AlertType {
  violation,
  warning,
  info;

  String get displayName {
    switch (this) {
      case AlertType.violation:
        return 'Violation';
      case AlertType.warning:
        return 'Warning';
      case AlertType.info:
        return 'Info';
    }
  }
}

enum AlertSeverity {
  low,
  medium,
  high,
  critical;

  String get displayName {
    switch (this) {
      case AlertSeverity.low:
        return 'Low';
      case AlertSeverity.medium:
        return 'Medium';
      case AlertSeverity.high:
        return 'High';
      case AlertSeverity.critical:
        return 'Critical';
    }
  }
}

class AlertModel {
  final int id;
  final String? employeeId;
  final int? violationId;
  final String title;
  final String message;
  final AlertType alertType;
  final AlertSeverity severity;
  final bool isRead;
  final DateTime createdAt;
  final DateTime? readAt;

  const AlertModel({
    required this.id,
    this.employeeId,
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
    // ✅ Handle isRead as either bool or int
    final isReadValue = json['is_read'];
    final bool isRead = isReadValue is bool
        ? isReadValue
        : (isReadValue as int) == 1;

    return AlertModel(
      id: json['id'] as int,
      employeeId: json['employee_id'] as String?,
      violationId: json['violation_id'] as int?,
      title: json['title'] as String,
      message: json['message'] as String,
      alertType: AlertType.values.firstWhere(
        (e) => e.name == (json['alert_type'] as String).toLowerCase(),
        orElse: () => AlertType.info,
      ),
      severity: AlertSeverity.values.firstWhere(
        (e) => e.name == (json['severity'] as String).toLowerCase(),
        orElse: () => AlertSeverity.medium,
      ),
      isRead: isRead,
      createdAt: DateTime.parse(json['created_at'] as String),
      readAt: json['read_at'] != null
          ? DateTime.parse(json['read_at'] as String)
          : null,
    );
  }

  /// ✅ SQLite map with employee_id
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'employee_id': employeeId,
      'violation_id': violationId,
      'title': title,
      'message': message,
      'alert_type': alertType.name,
      'severity': severity.name,
      'is_read': isRead ? 1 : 0,
      'created_at': createdAt.millisecondsSinceEpoch,
      'read_at': readAt?.millisecondsSinceEpoch,
    };
  }

  /// ✅ Quick copy for marking as read
  AlertModel copyWith({bool? isRead, DateTime? readAt}) {
    return AlertModel(
      id: id,
      employeeId: employeeId,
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
