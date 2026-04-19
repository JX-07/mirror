import 'package:go_router/go_router.dart';
import 'package:kakitravel/features/user/profile/budget.dart';
import 'package:kakitravel/features/user/profile/edit_profile.dart';
import 'package:kakitravel/features/user/profile/interests.dart';
import 'package:kakitravel/features/user/profile/party.dart';
import 'package:kakitravel/features/user/profile/preferences.dart';
import 'package:kakitravel/features/user/profile/profile.dart';
import 'package:kakitravel/features/user/tests.dart';
import 'package:kakitravel/features/user/welcome/welcome.dart';
import 'package:kakitravel/features/user/welcome/login.dart';
import 'package:kakitravel/features/user/welcome/sign_up.dart';
import 'package:kakitravel/features/user/discover/discover.dart';
import 'package:kakitravel/features/user/home/home.dart';
import 'package:kakitravel/features/user/main_shell.dart';

import 'package:kakitravel/features/user/translate/translate.dart';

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
        GoRoute(
          path: '/profile',
          builder: (context, state) => const Profile(),
        ),
        GoRoute(path: '/translate', builder: (context, state) => const Translate())
        /*GoRoute(path: '/trips', builder: (context, state) => const DiscoverScreen()),
            GoRoute(path: '/translate', builder: (context, state) => const DiscoverScreen())*/
      ],
    ),
    GoRoute(
      path: '/edit_profile',
      builder: (context, state) => const EditProfile(),
    ),
    GoRoute(
      path: '/preferences',
      builder: (context, state) => const Preferences(),
    ),
    GoRoute(
      path: '/party',
      builder: (context, state) => const Party(),
    ),
    GoRoute(
      path: '/budget',
      builder: (context, state) => const Budget(),
    ),
    GoRoute(
      path: '/interests',
      builder: (context, state) => const Interests(),
    ),
    GoRoute(
      path: '/',
      redirect: (context, state) => '/welcome',
    ),
  ],
);
