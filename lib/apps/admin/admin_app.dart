import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kakitravel/core/theme/app_theme.dart';
import 'package:kakitravel/features/admin/dashboard.dart';
import 'package:kakitravel/features/admin/login.dart';

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'KakiTravel - Admin',
      theme: AppTheme.lightTheme,
      routerConfig: adminRouter,
    );
  }
}

final adminRouter = GoRouter(
  initialLocation: '/admin/login',
  routes: [
    GoRoute(
      path: '/admin/login',
      builder: (context, state) => const AdminLogin(), // Using separate admin login
    ),
    GoRoute(
      path: '/admin/dashboard',
      builder: (context, state) => const AdminDashboard(),
    ),
  ],
);
