import 'package:go_router/go_router.dart';
import 'package:kakitravel/features/tests.dart';
import 'package:kakitravel/features/welcome/welcome.dart';
import 'package:kakitravel/features/welcome/login.dart';
import 'package:kakitravel/features/welcome/sign_up.dart';
import 'package:kakitravel/features/discover/discover.dart';
import 'package:kakitravel/features/home/home.dart';
import 'package:kakitravel/features/main_shell.dart';

final appRouter = GoRouter(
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
          path: '/tests',
          builder: (context, state) => const Tests(),
        ),
        /*GoRoute(path: '/trips', builder: (context, state) => const DiscoverScreen()),
            GoRoute(path: '/translate', builder: (context, state) => const DiscoverScreen()),
            GoRoute(path: '/user', builder: (context, state) => const DiscoverScreen()),*/
      ],
    ),
    GoRoute(
      path: '/',
      redirect: (context, state) => '/welcome',
    ),
  ],
);
