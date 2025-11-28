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
   *  LOGIN – backend returns tokens + employee_id
   * ---------------------------------------------------------- */
  Future<void> login(String username, String password) async {
    final response = await _apiClient.post(
      ApiEndpoints.login,
      data: {'username': username, 'password': password},
    );

    final data = response.data;
    if (data == null || data is! Map<String, dynamic>) {
      throw Exception("Invalid response from server");
    }
    if (data.containsKey("detail")) {
      throw Exception(data["detail"]);
    }
    if (!data.containsKey("access_token") ||
        !data.containsKey("refresh_token")) {
      throw Exception("Missing tokens in response");
    }

    // Save tokens
    await _tokenStorage.saveAccessToken(data['access_token']);
    await _tokenStorage.saveRefreshToken(data['refresh_token']);

    // Save employee ID
    final employeeId = data['employee_id']?.toString() ?? '';
    if (employeeId.isEmpty) {
      throw Exception("Missing employee_id in login response");
    }
    await _tokenStorage.saveEmployeeId(employeeId);

    // Inject ApiClient + TokenStorage into NotificationService
    NotificationService().injectApiClient(_apiClient, _tokenStorage);

    // Fetch user profile
    final user = await getUserProfile();

    // Upload FCM token
    final fcmToken = await NotificationService().getToken();
    if (fcmToken != null) {
      await _apiClient.uploadFcmToken(fcmToken);
    }
  }

  /* ----------------------------------------------------------
   *  SIGNUP – backend returns UserOut (NO tokens)
   *  We immediately call login to obtain tokens
   * ---------------------------------------------------------- */
  Future<void> signup({
    required String username,
    required String email,
    required String password,
    String? fullName,
    String? employeeId,
    String? department,
  }) async {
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
      throw Exception("Invalid signup response");
    }
    if (data.containsKey("detail")) {
      throw Exception(data["detail"]);
    }

    // Login to get tokens + FCM
    await login(username, password);
  }

  /* ----------------------------------------------------------
   *  OTHER METHODS
   * ---------------------------------------------------------- */
  Future<UserModel> getUserProfile() async {
    final response = await _apiClient.get(ApiEndpoints.userProfile);
    return UserModel.fromJson(response.data);
  }

  Future<void> logout() async {
    try {
      await _apiClient.post(ApiEndpoints.logout);
    } finally {
      await _tokenStorage.clearTokens();
    }
  }
}
