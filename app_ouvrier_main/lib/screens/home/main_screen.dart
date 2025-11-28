import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'ergonomic_dashboard.dart';
import '../documents/documents_screen.dart';
import '../violations/violations_screen.dart';
import '../profile/profile_screen.dart';
import '../../providers/alert_provider.dart';
import '../../services/websocket_service.dart';
import '../../models/alert_model.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  StreamSubscription<AlertModel>? _alertSub;
  bool _isDialogShowing = false;

  OverlayEntry? _overlayEntry;

  void showOverlayNotification(AlertModel alert) {
    _overlayEntry?.remove();

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        top: 60,
        left: 20,
        right: 20,
        child: Material(
          elevation: 10,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade600,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning, color: Colors.white, size: 26),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "${alert.title}\n${alert.message}",
                    style: const TextStyle(color: Colors.white, fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);

    Future.delayed(const Duration(seconds: 3), () {
      _overlayEntry?.remove();
      _overlayEntry = null;
    });
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final wsService = Provider.of<WebSocketService>(context, listen: false);
      final alertProvider = Provider.of<AlertProvider>(context, listen: false);

      _alertSub = wsService.alertStream.listen((alert) async {
        // Add to provider list
        alertProvider.addAlert(alert);

        // 🔥 REAL-TIME POPUP
        if (mounted) {
          showOverlayNotification(alert);
        }

        // Show SnackBar
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("${alert.title}: ${alert.message}"),
              duration: const Duration(seconds: 3),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }

        // Show Dialog (if none is showing)
        if (!_isDialogShowing && mounted) {
          _isDialogShowing = true;
          await showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: Text(alert.title),
              content: Text(alert.message),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
          _isDialogShowing = false;
        }
      });
    });
  }

  @override
  void dispose() {
    _alertSub?.cancel();
    super.dispose();
  }

  Widget _buildScreen(int index) {
    switch (index) {
      case 0:
        return const ErgonomicDashboard();
      case 1:
        return const DocumentsScreen();
      case 2:
        return const ViolationsScreen();
      case 3:
        return const ProfileScreen();
      default:
        return const ErgonomicDashboard();
    }
  }

  void _onTap(int index) => setState(() => _currentIndex = index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('IAS Safety'),
        centerTitle: true,
        actions: [
          Consumer<AlertProvider>(
            builder: (_, alerts, __) {
              final count = alerts.unreadCount;
              return IconButton(
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.notifications),
                    if (count > 0)
                      Positioned(
                        right: -6,
                        top: -6,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          child: Center(
                            child: Text(
                              '$count',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                onPressed: () => Navigator.pushNamed(context, '/alerts'),
              );
            },
          ),
        ],
      ),
      body: _buildScreen(_currentIndex),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTap,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
            icon: Icon(Icons.description),
            label: 'Guidelines',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.warning),
            label: 'Violations',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}
