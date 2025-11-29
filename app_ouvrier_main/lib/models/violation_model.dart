enum ViolationType {
  ppe,
  posture;

  String get displayName {
    switch (this) {
      case ViolationType.ppe:
        return 'PPE Violation';
      case ViolationType.posture:
        return 'Posture Violation';
    }
  }
}

class ViolationModel {
  final int id;
  final int userId;
  final ViolationType type;
  final String severity;
  final int pointsDeducted;
  final String? evidenceUrl;
  final String? description;
  final DateTime timestamp;
  final bool acknowledged;
  final DateTime? acknowledgedAt;
  final double? confidence;
  final String? cameraId;
  final String? location;

  const ViolationModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.severity,
    required this.pointsDeducted,
    this.evidenceUrl,
    this.description,
    required this.timestamp,
    required this.acknowledged,
    this.acknowledgedAt,
    this.confidence,
    this.cameraId,
    this.location,
  });

  factory ViolationModel.fromJson(Map<String, dynamic> json) {
    // ✅ Handle acknowledged as either bool or int
    final acknowledgedValue = json['acknowledged'];
    final bool acknowledged = acknowledgedValue is bool
        ? acknowledgedValue
        : (acknowledgedValue as int) == 1;

    return ViolationModel(
      id: json['id'] as int,
      userId: json['user_id'] as int,
      type: ViolationType.values.firstWhere(
        (e) => e.name == json['violation_type'],
      ),
      severity: json['severity'] as String,
      pointsDeducted: json['points_deducted'] as int,
      evidenceUrl: json['evidence_url'] as String?,
      description: json['description'] as String?,
      timestamp: DateTime.parse(json['timestamp']),
      acknowledged: acknowledged,
      acknowledgedAt: json['acknowledged_at'] != null
          ? DateTime.parse(json['acknowledged_at'])
          : null,
      confidence: (json['confidence'] as num?)?.toDouble(),
      cameraId: json['camera_id'] as String?,
      location: json['location'] as String?,
    );
  }

  /// SQLite map (matches `violations` table)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'type': type.name, // enum → TEXT
      'severity': severity,
      'points_deducted': pointsDeducted,
      'evidence_url': evidenceUrl,
      'description': description,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'acknowledged': acknowledged ? 1 : 0,
      'acknowledged_at': acknowledgedAt?.millisecondsSinceEpoch,
      'confidence': confidence,
      'camera_id': cameraId,
      'location': location,
    };
  }

  /// Quick copy for acknowledge toggle
  ViolationModel copyWith({bool? acknowledged, DateTime? acknowledgedAt}) {
    return ViolationModel(
      id: id,
      userId: userId,
      type: type,
      severity: severity,
      pointsDeducted: pointsDeducted,
      evidenceUrl: evidenceUrl,
      description: description,
      timestamp: timestamp,
      acknowledged: acknowledged ?? this.acknowledged,
      acknowledgedAt: acknowledgedAt ?? this.acknowledgedAt,
      confidence: confidence,
      cameraId: cameraId,
      location: location,
    );
  }
}
