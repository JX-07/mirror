import 'package:go_router/go_router.dart';
import 'package:kakitravel/features/discover.dart';
import 'package:kakitravel/features/home.dart';
import 'package:kakitravel/features/main_shell.dart';

final appRouter = GoRouter(
  initialLocation: '/home',
    routes: [
      ShellRoute(
          builder: (context, state, child) => MainShell(child: child),
          routes: [
            GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
            GoRoute(path: '/explore', builder: (context, state) => const DiscoverScreen()),
            /*GoRoute(path: '/trips', builder: (context, state) => const DiscoverScreen()),
            GoRoute(path: '/translate', builder: (context, state) => const DiscoverScreen()),
            GoRoute(path: '/user', builder: (context, state) => const DiscoverScreen()),*/
          ]
      ),
    ]
);