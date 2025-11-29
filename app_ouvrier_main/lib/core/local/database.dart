import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../../models/safety_score_model.dart';
import '../../models/violation_model.dart';
import '../../models/alert_model.dart';
import '../../models/document_model.dart';

class AppDatabase {
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'ias_safety.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        // ✅ Safety Scores table
        await db.execute('''
          CREATE TABLE safety_scores(
            id INTEGER PRIMARY KEY,
            current_score REAL,
            total_violations INTEGER,
            ppe_violations INTEGER,
            posture_violations INTEGER,
            last_updated INTEGER
          )
        ''');

        // ✅ Violations table
        await db.execute('''
          CREATE TABLE violations(
            id INTEGER PRIMARY KEY,
            employee_id TEXT,
            type TEXT,
            severity TEXT,
            points_deducted INTEGER,
            evidence_url TEXT,
            description TEXT,
            timestamp INTEGER,
            acknowledged INTEGER,
            acknowledged_at INTEGER,
            confidence REAL,
            camera_id TEXT,
            location TEXT
          )
        ''');

        // ✅ FIXED: Alerts table with employee_id (not user_id)
        await db.execute('''
          CREATE TABLE alerts(
            id INTEGER PRIMARY KEY,
            employee_id TEXT,
            violation_id INTEGER,
            title TEXT,
            message TEXT,
            alert_type TEXT,
            severity TEXT,
            is_read INTEGER,
            created_at INTEGER,
            read_at INTEGER
          )
        ''');

        // ✅ Documents table
        await db.execute('''
          CREATE TABLE documents(
            id INTEGER PRIMARY KEY,
            title TEXT,
            description TEXT,
            category TEXT,
            file_url TEXT,
            thumbnail_url TEXT,
            content TEXT
          )
        ''');
      },
    );
  }

  // ✅ Safety Score operations
  Future<void> saveSafetyScore(SafetyScoreModel score) async {
    final db = await database;
    await db.insert('safety_scores', {
      'current_score': score.currentScore,
      'total_violations': score.totalViolations,
      'ppe_violations': score.ppeViolations,
      'posture_violations': score.postureViolations,
      'last_updated': score.lastUpdated.millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ✅ Violation operations
  Future<void> saveViolation(ViolationModel violation) async {
    final db = await database;
    await db.insert('violations', {
      'id': violation.id,
      'employee_id': violation.userId,
      'type': violation.type.name,
      'severity': violation.severity,
      'points_deducted': violation.pointsDeducted,
      'evidence_url': violation.evidenceUrl,
      'description': violation.description,
      'timestamp': violation.timestamp.millisecondsSinceEpoch,
      'acknowledged': violation.acknowledged ? 1 : 0,
      'acknowledged_at': violation.acknowledgedAt?.millisecondsSinceEpoch,
      'confidence': violation.confidence,
      'camera_id': violation.cameraId,
      'location': violation.location,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ✅ Alert operations - FIXED with employee_id
  Future<void> saveAlert(AlertModel alert) async {
    final db = await database;
    await db.insert('alerts', {
      'id': alert.id,
      'employee_id': alert.employeeId,
      'violation_id': alert.violationId,
      'title': alert.title,
      'message': alert.message,
      'alert_type': alert.alertType.name,
      'severity': alert.severity.name,
      'is_read': alert.isRead ? 1 : 0,
      'created_at': alert.createdAt.millisecondsSinceEpoch,
      'read_at': alert.readAt?.millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ✅ Document operations
  Future<void> saveDocument(DocumentModel document) async {
    final db = await database;
    await db.insert('documents', {
      'id': document.id,
      'title': document.title,
      'description': document.description,
      'category': document.category,
      'file_url': document.fileUrl,
      'thumbnail_url': document.thumbnailUrl,
      'content': document.content,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ✅ Clear all data
  Future<void> clearAll() async {
    final db = await database;
    await db.delete('safety_scores');
    await db.delete('violations');
    await db.delete('alerts');
    await db.delete('documents');
  }
}
