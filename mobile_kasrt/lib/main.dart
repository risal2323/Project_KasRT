import 'package:flutter/material.dart';
import 'config/app_theme.dart';
import 'services/auth_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/bendahara/bendahara_dashboard_screen.dart';
import 'screens/warga/warga_dashboard_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const KasRtApp());
}

class KasRtApp extends StatelessWidget {
  const KasRtApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KasRT Mobile',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}

/// Layar Splash untuk memeriksa apakah user sudah login sebelumnya
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  void _checkSession() async {
    await Future.delayed(const Duration(milliseconds: 600));
    final cachedUser = await AuthService().getCachedUser();

    if (!mounted) return;

    if (cachedUser != null) {
      if (cachedUser.role.toLowerCase() == 'bendahara') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => BendaharaDashboardScreen(user: cachedUser)),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => WargaDashboardScreen(user: cachedUser)),
        );
      }
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(
          color: AppTheme.primary,
        ),
      ),
    );
  }
}
