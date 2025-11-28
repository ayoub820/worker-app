import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'core/api/api_client.dart';
import 'core/auth/token_storage.dart';
import 'core/local/database.dart';

import 'providers/auth_provider.dart';
import 'providers/score_provider.dart';
import 'providers/violation_provider.dart';
import 'providers/alert_provider.dart';
import 'providers/document_provider.dart';

import 'services/sync_service.dart';
import 'services/websocket_service.dart';
import 'services/notification_service.dart';

import 'repositories/auth_repository.dart';
import 'repositories/score_repository.dart';
import 'repositories/violation_repository.dart';
import 'repositories/alert_repository.dart';
import 'repositories/document_repository.dart';
import 'repositories/sync_repository.dart';

import 'screens/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/signup_screen.dart';
import 'screens/home/main_screen.dart';
import 'screens/alerts/alert_feed_screen.dart';
import 'screens/violations/incident_detail_screen.dart';
import 'screens/documents/documents_screen.dart';
import 'screens/documents/document_detail_screen.dart';

import 'constants/app_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Create a temporary ApiClient & TokenStorage to inject to NotificationService
  final tempApiClient = ApiClient(tokenStorage: TokenStorage());
  final tempTokenStorage = TokenStorage();
  NotificationService().injectApiClient(tempApiClient, tempTokenStorage);

  // Initialize notifications (await to ensure token fetch & handlers registered before app starts)
  await NotificationService().initialize();

  runApp(const IASApp());
}

class IASApp extends StatelessWidget {
  const IASApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: _buildProviders().cast(),
      child: MaterialApp(
        title: 'IAS Safety',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.primary,
            primary: AppColors.primary,
            secondary: AppColors.secondary,
          ),
          useMaterial3: true,
        ),
        initialRoute: '/',
        routes: _buildRoutes(),
      ),
    );
  }

  List _buildProviders() {
    final apiClient = ApiClient(tokenStorage: TokenStorage());
    final db = AppDatabase();

    final authRepo = AuthRepository(
      apiClient: apiClient,
      tokenStorage: TokenStorage(),
    );
    final scoreRepo = ScoreRepository(apiClient: apiClient);
    final violationRepo = ViolationRepository(apiClient: apiClient);
    final alertRepo = AlertRepository(apiClient: apiClient);
    final documentRepo = DocumentRepository(apiClient: apiClient);
    final syncRepo = SyncRepository(apiClient: apiClient);

    final syncService = SyncService(
      syncRepository: syncRepo,
      tokenStorage: TokenStorage(),
      database: db,
    );

    final wsService = WebSocketService();
    // keep injection in buildProviders as well (fine to re-inject)
    NotificationService().injectApiClient(apiClient, TokenStorage());

    final authProvider = AuthProvider(
      authRepo: authRepo,
      syncService: syncService,
      wsService: wsService,
      tokenStorage: TokenStorage(),
    );

    // Check saved login on app start
    authProvider.checkAuthStatus();

    return [
      Provider<ApiClient>.value(value: apiClient),
      Provider<AppDatabase>.value(value: db),
      Provider<SyncService>.value(value: syncService),
      Provider<WebSocketService>.value(value: wsService),
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider(
        create: (_) => ScoreProvider(scoreRepo: scoreRepo),
      ),
      ChangeNotifierProvider(
        create: (_) => ViolationProvider(violationRepo: violationRepo),
      ),
      ChangeNotifierProvider(
        create: (_) => AlertProvider(alertRepo: alertRepo),
      ),
      ChangeNotifierProvider(
        create: (_) => DocumentProvider(repo: documentRepo),
      ),
    ];
  }

  Map<String, WidgetBuilder> _buildRoutes() {
    return {
      '/': (_) => const SplashScreen(),
      '/login': (_) => const LoginScreen(),
      '/signup': (_) => const SignupScreen(),
      '/main': (_) => const MainScreen(),
      '/alerts': (_) => const AlertFeedScreen(),
      '/violation-detail': (_) => const IncidentDetailScreen(),
      '/documents': (_) => const DocumentsScreen(),
      '/document-detail': (_) => const DocumentDetailScreen(),
      '/home': (_) => const MainScreen(),
    };
  }
}
