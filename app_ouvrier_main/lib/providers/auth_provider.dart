import 'package:flutter/foundation.dart';
import '../repositories/auth_repository.dart';
import '../services/sync_service.dart';
import '../services/websocket_service.dart';
import '../core/auth/token_storage.dart';
import '../models/user_model.dart';
import '../services/notification_service.dart';

class AuthProvider with ChangeNotifier {
  final AuthRepository _authRepo;
  final SyncService _syncService;
  final WebSocketService _wsService;
  final TokenStorage _tokenStorage;

  AuthProvider({
    required AuthRepository authRepo,
    required SyncService syncService,
    required WebSocketService wsService,
    required TokenStorage tokenStorage,
  }) : _authRepo = authRepo,
       _syncService = syncService,
       _wsService = wsService,
       _tokenStorage = tokenStorage;

  UserModel? _currentUser;
  bool _isLoading = false;
  String? _error;
  bool _syncCompleted = false;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get syncCompleted => _syncCompleted;
  bool get isAuthenticated => _currentUser != null;

  Future<bool> login(String username, String password) async {
    _setBusy(true);
    try {
      await _authRepo.login(username, password);
      _currentUser = await _authRepo.getUserProfile();
      await _syncService.performInitialSync();
      _syncCompleted = true;

      // WebSocket connection
      await _wsService.connect(_currentUser!.id.toString());

      // Ensure notification token is sent after login
      // ✅ Use your existing _authRepo.apiClient and _tokenStorage
      NotificationService().injectApiClient(_authRepo.apiClient, _tokenStorage);
      await NotificationService().initialize();

      return true;
    } catch (e, stack) {
      _error = e.toString();
      debugPrint('❌ Login failed: $_error\n$stack');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signup({
    required String username,
    required String email,
    required String password,
    String? fullName,
    String? employeeId,
    String? department,
  }) async {
    _setBusy(true);
    try {
      await _authRepo.signup(
        username: username,
        email: email,
        password: password,
        fullName: fullName,
        employeeId: employeeId,
        department: department,
      );
      return await login(username, password);
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> logout() async {
    try {
      await _authRepo.logout();
      _wsService.disconnect(); // void – no await
      await _tokenStorage.clearTokens();
      _currentUser = null;
      _syncCompleted = false;
    } catch (e) {
      debugPrint('❌ Logout error: $e');
    } finally {
      notifyListeners();
    }
  }

  Future<void> checkAuthStatus() async {
    final token = await _tokenStorage.getAccessToken();
    if (token == null || token.isEmpty) {
      await logout();
      return;
    }
    try {
      _currentUser = await _authRepo.getUserProfile();
      await _wsService.connect(_currentUser!.id.toString());
      notifyListeners();
    } catch (e) {
      await logout();
    }
  }

  void _setBusy(bool busy) {
    _isLoading = busy;
    notifyListeners();
  }
}
