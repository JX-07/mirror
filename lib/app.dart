import 'package:flutter/material.dart';
import 'package:kakitravel/core/router/app_router.dart';
import 'package:kakitravel/core/theme/app_theme.dart';
import 'package:kakitravel/core/services/auth_service.dart';

class KakiTravelApp extends StatefulWidget {
  const KakiTravelApp({super.key});

  @override
  State<KakiTravelApp> createState() => _KakiTravelAppState();
}

class _KakiTravelAppState extends State<KakiTravelApp> {
  final AuthService _authService = AuthService();
  bool _isCheckingSession = true;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final user = await _authService.checkSession();
    if (user != null) {
      if (user['is_admin'] == true) {
        appRouter.go('/dashboard');
      } else {
        appRouter.go('/home');
      }
    }
    setState(() => _isCheckingSession = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingSession) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.themeNotifier.value == ThemeMode.dark
            ? AppTheme.darkTheme
            : AppTheme.lightTheme,
        home: const Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.themeNotifier,
      builder: (_, ThemeMode currentMode, __) {
        return MaterialApp.router(
          title: 'KakiTravel',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: currentMode,
          routerConfig: appRouter,
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}
