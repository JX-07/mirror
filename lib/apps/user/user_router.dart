import 'package:go_router/go_router.dart';
import 'package:kakitravel/features/user/discover/saved.dart';
import 'package:kakitravel/features/user/profile/budget.dart';
import 'package:kakitravel/features/user/profile/edit_profile.dart';
import 'package:kakitravel/features/user/profile/interests.dart';
import 'package:kakitravel/features/user/profile/party.dart';
import 'package:kakitravel/features/user/profile/preferences.dart';
import 'package:kakitravel/features/user/profile/profile.dart';
import 'package:kakitravel/features/user/tests.dart';
import 'package:kakitravel/features/user/trips/itinerary.dart';
import 'package:kakitravel/features/user/trips/manage_access.dart';
import 'package:kakitravel/features/user/trips/new_trip.dart';
import 'package:kakitravel/features/user/trips/trips.dart';
import 'package:kakitravel/features/user/welcome/welcome.dart';
import 'package:kakitravel/features/user/trips/join_trip.dart';
import 'package:kakitravel/features/user/welcome/login.dart';
import 'package:kakitravel/features/user/welcome/sign_up.dart';
import 'package:kakitravel/features/user/discover/discover.dart';
import 'package:kakitravel/features/user/home/home.dart';
import 'package:kakitravel/features/user/main_shell.dart';
import 'package:kakitravel/features/user/translate/translate.dart';
import 'package:kakitravel/features/user/translate/translate_speech.dart';

final appRouter = GoRouter(
  initialLocation: '/welcome',
  routes: [
    //pages accessed before enter nav bar
    GoRoute(path: '/welcome', builder: (context, state) => const Welcome()),
    GoRoute(path: '/login', builder: (context, state) => const Login()),
    GoRoute(path: '/signup', builder: (context, state) => const SignUp()),
    //nav bar pages routes
    ShellRoute(
      builder: (context, state, child) => MainShell(child: child),
      routes: [
        GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
        GoRoute(path: '/explore', builder: (context, state) => const DiscoverScreen(),
        ),
        GoRoute(path: '/translate', builder: (context, state) => const TranslateScreen()),
        GoRoute(path: '/trips', builder: (context, state) => const Trips()),
        GoRoute(path: '/tests', builder: (context, state) => const Tests()),
        GoRoute(path: '/profile', builder: (context, state) => const Profile()),
      ],
    ),
    //profile routes
    GoRoute(
      path: '/edit_profile',
      builder: (context, state) => const EditProfile(),
    ),
    GoRoute(
      path: '/preferences',
      builder: (context, state) => const Preferences(),
    ),
    GoRoute(path: '/party', builder: (context, state) => const Party()),
    GoRoute(path: '/budget', builder: (context, state) => const Budget()),
    GoRoute(path: '/interests', builder: (context, state) => const Interests()),
    //discover routes
    GoRoute(path: '/saved', builder: (context, state) => const Saved()),
    //translate routes 
    GoRoute(path: '/translate_speech', builder: (context, state) => const TranslateSpeech()),
    //trip routes
    GoRoute(path: '/new_trip', builder: (context, state) => const NewTrip()),
    GoRoute(path: '/itinerary/:id', builder: (context, state) {
      final id = int.parse(state.pathParameters['id']!);
      return Itinerary(tripId: id);
    }),
    GoRoute(path: '/manage_access/:id', builder: (context, state) {
      final id = int.parse(state.pathParameters['id']!);
      return ManageAccess(tripId: id);
    }),
    GoRoute(path: '/join/:token', builder: (context, state) {
      final token = state.pathParameters['token']!;
      return JoinTrip(token: token);
    }),
    //default
    GoRoute(path: '/', redirect: (context, state) => '/welcome'),
  ],
);
