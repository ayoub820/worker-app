import 'safety_score_model.dart';
import 'violation_model.dart';
import 'alert_model.dart';
import 'document_model.dart';
import 'user_model.dart';

/// Full dump returned by `/api/sync/initial`
class InitialSyncResponse {
  final UserModel user;
  final SafetyScoreModel currentScore;
  final List<ViolationModel> violations;
  final List<AlertModel> alerts;
  final List<DocumentModel> documents;

  InitialSyncResponse({
    required this.user,
    required this.currentScore,
    required this.violations,
    required this.alerts,
    required this.documents,
  });

  factory InitialSyncResponse.fromJson(Map<String, dynamic> json) {
    return InitialSyncResponse(
      user: UserModel.fromJson(json['user']),
      currentScore: SafetyScoreModel.fromJson(json['current_score']),
      violations: (json['violations'] as List)
          .map((v) => ViolationModel.fromJson(v))
          .toList(),
      alerts: (json['alerts'] as List)
          .map((a) => AlertModel.fromJson(a))
          .toList(),
      documents: (json['documents'] as List)
          .map((d) => DocumentModel.fromJson(d))
          .toList(),
    );
  }
}

/// Delta changes returned by `/api/sync/delta`
class DeltaSyncResponse {
  final List<ViolationModel> newViolations;
  final List<AlertModel> newAlerts;
  final List<DocumentModel> updatedDocuments;
  final List<int> deletedViolationIds; // ids to remove locally
  final List<int> deletedAlertIds;
  final DateTime serverTime; // use as new "lastSync" timestamp

  DeltaSyncResponse({
    required this.newViolations,
    required this.newAlerts,
    required this.updatedDocuments,
    required this.deletedViolationIds,
    required this.deletedAlertIds,
    required this.serverTime,
  });

  factory DeltaSyncResponse.fromJson(Map<String, dynamic> json) {
    return DeltaSyncResponse(
      newViolations: (json['new_violations'] as List)
          .map((v) => ViolationModel.fromJson(v))
          .toList(),
      newAlerts: (json['new_alerts'] as List)
          .map((a) => AlertModel.fromJson(a))
          .toList(),
      updatedDocuments: (json['updated_documents'] as List)
          .map((d) => DocumentModel.fromJson(d))
          .toList(),
      deletedViolationIds: (json['deleted_violation_ids'] as List)
          .cast<int>(),
      deletedAlertIds: (json['deleted_alert_ids'] as List)
          .cast<int>(),
      serverTime: DateTime.parse(json['server_time']),
    );
  }
}