import 'package:go_router/go_router.dart';
import 'package:kakitravel/features/admin/cities.dart';
import 'package:kakitravel/features/admin/dashboard.dart';
import 'package:kakitravel/features/admin/locations.dart';
import 'package:kakitravel/features/admin/main_shell.dart';

final appRouter = GoRouter(
  initialLocation: '/dashboard',
  routes: [
    // GoRoute(
    //   path: '/welcome',
    //   builder: (context, state) => const Welcome(),
    // ),
    ShellRoute(
      builder: (context, state, child) => MainShell(child: child),
      routes: [
        GoRoute(
          path: '/dashboard',
          builder: (context, state) => const Dashboard(),
        ),
        GoRoute(
          path: '/cities',
          builder: (context, state) => const Cities(),
        ),
        GoRoute(
          path: '/locations',
          builder: (context, state) => const Locations(),
        ),

      ],
    ),
    GoRoute(
      path: '/',
      builder: (context, state) => const Dashboard(),
    ),
  ],
);
