// lib/repositories/auth_repository.dart
import '../core/api/api_client.dart';
import '../core/api/endpoints.dart';
import '../core/auth/token_storage.dart';
import '../models/user_model.dart';
import '../services/notification_service.dart';

class AuthRepository {
  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;
  ApiClient get apiClient => _apiClient;

  AuthRepository({
    required ApiClient apiClient,
    required TokenStorage tokenStorage,
  }) : _apiClient = apiClient,
       _tokenStorage = tokenStorage;

  /* ----------------------------------------------------------
   *  LOGIN – authentication + token save + FCM register
   * ---------------------------------------------------------- */
  Future<void> login(String username, String password) async {
    try {
      print('🔐 [AuthRepo] Starting login for: $username');

      final response = await _apiClient.post(
        ApiEndpoints.login,
        data: {'username': username, 'password': password},
      );

      final data = response.data;
      if (data == null || data is! Map<String, dynamic>) {
        throw Exception("❌ Invalid response from server");
      }

      if (data.containsKey("detail")) {
        throw Exception(data["detail"]);
      }

      if (!data.containsKey("access_token") ||
          !data.containsKey("refresh_token")) {
        throw Exception("❌ Missing tokens in response");
      }

      // ✅ Save tokens
      final accessToken = data['access_token'].toString();
      final refreshToken = data['refresh_token'].toString();
      final employeeId = data['employee_id']?.toString() ?? '';

      if (employeeId.isEmpty) {
        throw Exception("❌ Missing employee_id in login response");
      }

      await _tokenStorage.saveAccessToken(accessToken);
      await _tokenStorage.saveRefreshToken(refreshToken);
      await _tokenStorage.saveEmployeeId(employeeId);

      print('✅ [AuthRepo] Tokens saved for emp_id: $employeeId');

      // ✅ Inject NotificationService (must happen before initialize)
      NotificationService().injectApiClient(_apiClient, _tokenStorage);

      // ✅ Fetch user profile
      final user = await getUserProfile();
      print('✅ [AuthRepo] User profile fetched: ${user.username}');

      // ✅ Register FCM token ONLY ONCE after login
      await _registerFcmToken(employeeId);
    } catch (e, st) {
      print('❌ [AuthRepo] Login error: $e\n$st');
      rethrow;
    }
  }

  /* ----------------------------------------------------------
   *  SIGNUP – create account + auto-login + FCM register
   * ---------------------------------------------------------- */
  Future<void> signup({
    required String username,
    required String email,
    required String password,
    String? fullName,
    String? employeeId,
    String? department,
  }) async {
    try {
      print('✍️  [AuthRepo] Starting signup for: $username');

      final response = await _apiClient.post(
        ApiEndpoints.signup,
        data: {
          'username': username,
          'email': email,
          'password': password,
          if (fullName != null) 'full_name': fullName,
          if (employeeId != null) 'employee_id': employeeId,
          if (department != null) 'department': department,
        },
      );

      final data = response.data;
      if (data == null || data is! Map<String, dynamic>) {
        throw Exception("❌ Invalid signup response");
      }

      if (data.containsKey("detail")) {
        throw Exception(data["detail"]);
      }

      // ✅ Backend returns TokenPair directly on signup
      if (!data.containsKey("access_token")) {
        throw Exception("❌ Backend should return tokens on signup");
      }

      final accessToken = data['access_token'].toString();
      final refreshToken = data['refresh_token'].toString();
      final respEmployeeId = data['employee_id']?.toString() ?? '';

      if (respEmployeeId.isEmpty) {
        throw Exception("❌ Missing employee_id in signup response");
      }

      // ✅ Save tokens
      await _tokenStorage.saveAccessToken(accessToken);
      await _tokenStorage.saveRefreshToken(refreshToken);
      await _tokenStorage.saveEmployeeId(respEmployeeId);

      print('✅ [AuthRepo] Tokens saved for signup emp_id: $respEmployeeId');

      // ✅ Inject NotificationService
      NotificationService().injectApiClient(_apiClient, _tokenStorage);

      // ✅ Fetch user profile
      final user = await getUserProfile();
      print('✅ [AuthRepo] User profile fetched: ${user.username}');

      // ✅ Register FCM token ONLY ONCE after signup
      await _registerFcmToken(respEmployeeId);
    } catch (e, st) {
      print('❌ [AuthRepo] Signup error: $e\n$st');
      rethrow;
    }
  }

  /* ----------------------------------------------------------
   *  REGISTER FCM TOKEN – internal helper
   * ---------------------------------------------------------- */
  Future<void> _registerFcmToken(String employeeId) async {
    try {
      print('📱 [AuthRepo] Getting FCM token...');

      final fcmToken = await NotificationService().getToken();
      if (fcmToken == null || fcmToken.isEmpty) {
        print('⚠️  [AuthRepo] FCM token is null, skipping registration');
        return;
      }

      print(
        '📱 [AuthRepo] Uploading FCM token (${fcmToken.substring(0, 20)}...)',
      );

      // ✅ Upload to backend
      final response = await _apiClient.put(
        ApiEndpoints.employeeFcmToken(employeeId),
        data: {'device_token': fcmToken, 'platform': 'android'},
      );

      if (response.statusCode == 200) {
        print('✅ [AuthRepo] FCM token registered successfully for $employeeId');
      } else {
        print(
          '⚠️  [AuthRepo] FCM registration returned status ${response.statusCode}',
        );
      }
    } catch (e, st) {
      print('❌ [AuthRepo] FCM token registration failed: $e\n$st');
      // Don't rethrow - FCM is non-critical, auth should still succeed
    }
  }

  /* ----------------------------------------------------------
   *  GET USER PROFILE
   * ---------------------------------------------------------- */
  Future<UserModel> getUserProfile() async {
    try {
      print('👤 [AuthRepo] Fetching user profile...');

      final response = await _apiClient.get(ApiEndpoints.userProfile);
      final user = UserModel.fromJson(response.data);

      print('✅ [AuthRepo] Profile loaded: ${user.username}');
      return user;
    } catch (e, st) {
      print('❌ [AuthRepo] Get profile error: $e\n$st');
      rethrow;
    }
  }

  /* ----------------------------------------------------------
   *  LOGOUT
   * ---------------------------------------------------------- */
  Future<void> logout() async {
    try {
      print('🚪 [AuthRepo] Logging out...');

      await _apiClient.post(ApiEndpoints.logout);
      print('✅ [AuthRepo] Logout API called');
    } catch (e) {
      print('⚠️  [AuthRepo] Logout API error: $e');
    } finally {
      await _tokenStorage.clearTokens();
      print('✅ [AuthRepo] Tokens cleared');
    }
  }
}
