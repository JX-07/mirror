import 'package:flutter/material.dart';
import 'package:kakitravel/apps/admin/admin_router.dart';
import 'package:kakitravel/core/theme/app_theme.dart';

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

final adminRouter = appRouter;
