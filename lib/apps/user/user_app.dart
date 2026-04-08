import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kakitravel/core/theme/app_theme.dart';
import 'package:kakitravel/features/user/tests.dart';
import 'package:kakitravel/features/user/welcome/welcome.dart';
import 'package:kakitravel/features/user/welcome/login.dart';
import 'package:kakitravel/features/user/welcome/sign_up.dart';
import 'package:kakitravel/features/user/discover/discover.dart';
import 'package:kakitravel/features/user/home/home.dart';
import 'package:kakitravel/features/user/main_shell.dart';
import 'package:kakitravel/features/user/translate/translate.dart';
import 'package:kakitravel/features/user/trips/trips.dart';
import 'package:kakitravel/features/user/user.dart';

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

final userRouter = GoRouter(
  initialLocation: '/welcome',
  routes: [
    GoRoute(
      path: '/welcome',
      builder: (context, state) => const Welcome(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const Login(),
    ),
    GoRoute(
      path: '/signup',
      builder: (context, state) => const SignUp(),
    ),
    ShellRoute(
      builder: (context, state, child) => MainShell(child: child),
      routes: [
        GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
        GoRoute(
          path: '/explore',
          builder: (context, state) => const DiscoverScreen(),
        ),
        GoRoute(
          path: '/trips',
          builder: (context, state) => const TripsScreen(),
        ),
        GoRoute(
          path: '/translate',
          builder: (context, state) => const TranslateScreen(),
        ),
        GoRoute(
          path: '/user',
          builder: (context, state) => const UserProfileScreen(),
        ),
        GoRoute(
          path: '/tests',
          builder: (context, state) => const Tests(),
        ),
      ],
    ),
    GoRoute(
      path: '/',
      redirect: (context, state) => '/welcome',
    ),
  ],
);
