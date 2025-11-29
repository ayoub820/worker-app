// lib/providers/auth_provider.dart
import 'package:flutter/foundation.dart';
import '../repositories/auth_repository.dart';
import '../services/sync_service.dart';
import '../services/websocket_service.dart';
import '../services/notification_service.dart';
import '../core/auth/token_storage.dart';
import '../models/user_model.dart';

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

  /* ----------------------------------------------------------
   *  LOGIN FLOW
   * ---------------------------------------------------------- */
  Future<bool> login(String username, String password) async {
    _setBusy(true);
    _error = null;

    try {
      print('🔐 [AuthProvider] Login started for: $username');

      // Step 1: Authenticate
      await _authRepo.login(username, password);
      print('✅ [AuthProvider] Step 1: Authenticated');

      // Step 2: Get user profile
      _currentUser = await _authRepo.getUserProfile();
      print(
        '✅ [AuthProvider] Step 2: Profile loaded: ${_currentUser?.username}',
      );
      notifyListeners();

      // Step 3: Sync data
      await _syncService.performInitialSync();
      _syncCompleted = true;
      print('✅ [AuthProvider] Step 3: Data synced');
      notifyListeners();

      // Step 4: Connect WebSocket
      await _wsService.connect(_currentUser!.employeeId!);
      print('✅ [AuthProvider] Step 4: WebSocket connected');

      // Step 5: Initialize notifications (FCM already registered in AuthRepo)
      NotificationService().injectApiClient(_authRepo.apiClient, _tokenStorage);
      await NotificationService().initialize();
      print('✅ [AuthProvider] Step 5: Notifications initialized');

      print('✅ [AuthProvider] ✅ LOGIN COMPLETE');
      return true;
    } catch (e, stack) {
      _error = e.toString();
      print('❌ [AuthProvider] Login failed: $_error\n$stack');
      return false;
    } finally {
      _setBusy(false);
      notifyListeners();
    }
  }

  /* ----------------------------------------------------------
   *  SIGNUP FLOW
   * ---------------------------------------------------------- */
  Future<bool> signup({
    required String username,
    required String email,
    required String password,
    String? fullName,
    String? employeeId,
    String? department,
  }) async {
    _setBusy(true);
    _error = null;

    try {
      print('✍️  [AuthProvider] Signup started for: $username');

      // Step 1: Create account (includes FCM registration)
      await _authRepo.signup(
        username: username,
        email: email,
        password: password,
        fullName: fullName,
        employeeId: employeeId,
        department: department,
      );
      print('✅ [AuthProvider] Step 1: Account created');

      // Step 2: Get user profile
      _currentUser = await _authRepo.getUserProfile();
      print(
        '✅ [AuthProvider] Step 2: Profile loaded: ${_currentUser?.username}',
      );
      notifyListeners();

      // Step 3: Sync data
      await _syncService.performInitialSync();
      _syncCompleted = true;
      print('✅ [AuthProvider] Step 3: Data synced');
      notifyListeners();

      // Step 4: Connect WebSocket
      await _wsService.connect(_currentUser!.employeeId!);
      print('✅ [AuthProvider] Step 4: WebSocket connected');

      // Step 5: Initialize notifications
      NotificationService().injectApiClient(_authRepo.apiClient, _tokenStorage);
      await NotificationService().initialize();
      print('✅ [AuthProvider] Step 5: Notifications initialized');

      print('✅ [AuthProvider] ✅ SIGNUP COMPLETE');
      return true;
    } catch (e, stack) {
      _error = e.toString();
      print('❌ [AuthProvider] Signup failed: $_error\n$stack');
      return false;
    } finally {
      _setBusy(false);
      notifyListeners();
    }
  }

  /* ----------------------------------------------------------
   *  LOGOUT
   * ---------------------------------------------------------- */
  Future<void> logout() async {
    try {
      print('🚪 [AuthProvider] Logout started');

      await _authRepo.logout();
      _wsService.disconnect();
      await _tokenStorage.clearTokens();
      NotificationService().dispose();

      _currentUser = null;
      _syncCompleted = false;

      print('✅ [AuthProvider] ✅ LOGOUT COMPLETE');
    } catch (e) {
      print('❌ [AuthProvider] Logout error: $e');
    } finally {
      notifyListeners();
    }
  }

  /* ----------------------------------------------------------
   *  CHECK AUTH STATUS (on app start)
   * ---------------------------------------------------------- */
  Future<void> checkAuthStatus() async {
    try {
      print('🔍 [AuthProvider] Checking auth status...');

      final token = await _tokenStorage.getAccessToken();

      if (token == null || token.isEmpty) {
        print('⚠️  [AuthProvider] No token found, logging out');
        await logout();
        return;
      }

      print('✅ [AuthProvider] Token found, fetching profile...');

      _currentUser = await _authRepo.getUserProfile();
      await _wsService.connect(_currentUser!.employeeId!);

      NotificationService().injectApiClient(_authRepo.apiClient, _tokenStorage);
      await NotificationService().initialize();

      print('✅ [AuthProvider] Auth status verified');
    } catch (e) {
      print('❌ [AuthProvider] Auth status check failed: $e');
      await logout();
    } finally {
      notifyListeners();
    }
  }

  /* ----------------------------------------------------------
   *  HELPERS
   * ---------------------------------------------------------- */
  void _setBusy(bool busy) {
    _isLoading = busy;
    notifyListeners();
  }
}
