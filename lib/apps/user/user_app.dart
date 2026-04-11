import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kakitravel/core/theme/app_theme.dart';
import 'package:kakitravel/apps/user/user_router.dart';

class UserApp extends StatelessWidget {
  const UserApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'KakiTravel - User',
      theme: AppTheme.lightTheme,
      routerConfig: userRouter,
    );
  }
}

final userRouter = appRouter;