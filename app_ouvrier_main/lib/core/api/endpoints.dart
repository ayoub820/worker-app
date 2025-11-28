class ApiEndpoints {
  // IMPORTANT: Update these with your backend URL
  static const String baseUrl = 'http://10.226.23.63:8000';
  static const String wsUrl = 'ws://10.226.23.63:8000';

  // For Android Emulator use: http://10.0.2.2:8000
  // For iOS Simulator use: http://localhost:8000
  // For Physical Device use: http://YOUR_PC_IP:8000

  // Authentication
  static const String login = '/api/auth/login';
  static const String signup = '/api/auth/signup';
  static const String token = '/api/auth/token';
  static const String refreshToken = '/api/auth/refresh';
  static const String userProfile = '/api/auth/me';
  static const String logout = '/api/auth/logout';

  // Synchronization
  static const String initialSync = '/api/sync/initial';
  static const String deltaSync = '/api/sync/delta';

  // Safety Scores
  static const String currentScore = '/api/scores/current';
  static String scoreHistory(int days) => '/api/scores/history/$days';
  static const String leaderboard = '/api/scores/leaderboard';

  // Violations
  static const String violations = '/api/violations/';
  static String violationDetail(int id) => '/api/violations/$id';
  static const String acknowledgeViolation = '/api/violations/acknowledge';
  static const String unacknowledgedCount =
      '/api/violations/unacknowledged/count';
  static const String violationStats = '/api/violations/statistics/summary';

  // Alerts
  static const String alerts = '/api/alerts/';
  static const String unreadCount = '/api/alerts/unread/count';
  static const String markAlertsRead = '/api/alerts/mark-read';
  static const String markAllRead = '/api/alerts/mark-all-read';
  static String deleteAlert(int id) => '/api/alerts/$id';

  // Documents
  static const String documents = '/api/documents/';
  static const String documentCategories = '/api/documents/categories';
  static String documentDetail(int id) => '/api/documents/$id';

  // Detection
  static const String detectionEvent = '/api/detection/event';

  // WebSocket
  static String webSocket(String userId) => '/ws/$userId';

  // Helper methods
  static String fullUrl(String endpoint) => '$baseUrl$endpoint';
  static String fullWsUrl(String endpoint) => '$wsUrl$endpoint';

  static const String registerToken = '/api/auth/register-token';
  static String employeePushToken(String eid) =>
      '/api/employees/$eid/push-token';
}
