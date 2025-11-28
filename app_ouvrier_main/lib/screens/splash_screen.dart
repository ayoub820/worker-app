import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import 'auth/login_screen.dart';
import 'home/ergonomic_dashboard.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigate();
  }

  Future<void> _navigate() async {
    final auth = context.read<AuthProvider>();
    await auth.checkAuthStatus(); // token check + profile fetch

    if (!mounted) return;
    final route = auth.isAuthenticated
        ? MaterialPageRoute(
            builder: (_) => const ErgonomicDashboard(),
          ) // main screen
        : MaterialPageRoute(builder: (_) => const LoginScreen()); // auth screen

    Navigator.of(context).pushReplacement(route);
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FlutterLogo(size: 120),
            SizedBox(height: 24),
            CircularProgressIndicator(strokeWidth: 3),
            SizedBox(height: 12),
            Text(
              'Industrial Safety System',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}
