import 'package:flutter/foundation.dart';
import '../core/auth/token_storage.dart';
import '../core/local/database.dart';
import '../models/sync_response_model.dart';
import '../repositories/sync_repository.dart';

/// Orchestrates the 3-step login + initial-sync flow:
/// 1. Authenticate (handled by AuthRepository, token stored).
/// 2. Call `/api/sync/initial` once.
/// 3. Persist everything to SQLite.
class SyncService {
  final SyncRepository _syncRepo;
  final TokenStorage _tokenStorage;
  final AppDatabase _db;

  SyncService({
    required SyncRepository syncRepository,
    required TokenStorage tokenStorage,
    required AppDatabase database,
  })  : _syncRepo = syncRepository,
        _tokenStorage = tokenStorage,
        _db = database;

  /// Step-2 & 3: fetch full dump and cache locally.
  Future<void> performInitialSync() async {
    debugPrint('🔄 Starting initial sync...');

    // 1. Ensure we have a token
    final token = await _tokenStorage.getAccessToken();
    if (token == null) throw Exception('No access token found');

    // 2. Remote call
    final InitialSyncResponse remote = await _syncRepo.getInitialSync();

    // 3. Clear old data (optional: keeps DB small)
    await _db.clearAll();

    // 4. Bulk insert
    await _db.saveSafetyScore(remote.currentScore);
    for (final v in remote.violations) await _db.saveViolation(v);
    for (final a in remote.alerts) await _db.saveAlert(a);
    for (final d in remote.documents) await _db.saveDocument(d);

    debugPrint('✅ Initial sync complete');
  }

  /// Periodic delta sync (called by background task or pull-to-refresh).
  /// Returns the server timestamp to store as new baseline.
  Future<DateTime> performDeltaSync(DateTime lastSync) async {
    debugPrint('🔄 Delta sync since $lastSync');

    final DeltaSyncResponse delta = await _syncRepo.getDeltaSync(lastSync);

    // Apply deltas
    for (final v in delta.newViolations) await _db.saveViolation(v);
    for (final a in delta.newAlerts) await _db.saveAlert(a);
    for (final d in delta.updatedDocuments) await _db.saveDocument(d);

    // TODO: delete local rows by ID lists when repositories expose delete methods

    debugPrint('✅ Delta sync complete');
    return delta.serverTime;
  }
}