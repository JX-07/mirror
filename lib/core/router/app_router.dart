import 'package:go_router/go_router.dart';
import 'package:kakitravel/features/user/profile/budget.dart';
import 'package:kakitravel/features/user/profile/edit_profile.dart';
import 'package:kakitravel/features/user/profile/interests.dart';
import 'package:kakitravel/features/user/profile/party.dart';
import 'package:kakitravel/features/user/profile/preferences.dart';
import 'package:kakitravel/features/user/profile/profile.dart';
import 'package:kakitravel/features/user/profile/settings.dart';
import 'package:kakitravel/features/user/translate/translate.dart';
import 'package:kakitravel/features/user/translate/translate_speech.dart';
import 'package:kakitravel/features/user/trips/itinerary.dart';
import 'package:kakitravel/features/user/trips/manage_access.dart';
import 'package:kakitravel/features/user/trips/new_trip.dart';
import 'package:kakitravel/features/user/trips/trip_public.dart';
import 'package:kakitravel/features/user/trips/tripmap.dart';
import 'package:kakitravel/features/user/trips/trips.dart';
import 'package:kakitravel/features/user/welcome/forget_password.dart';
import 'package:kakitravel/features/user/welcome/welcome.dart';
import 'package:kakitravel/features/user/welcome/login.dart';
import 'package:kakitravel/features/user/welcome/sign_up.dart';
import 'package:kakitravel/features/user/discover/discover.dart';
import 'package:kakitravel/features/user/home/home.dart';
import 'package:kakitravel/features/user/user_shell.dart';
import 'package:kakitravel/features/user/trips/join_trip.dart';

// Admin Imports
import 'package:kakitravel/features/admin/cities.dart';
import 'package:kakitravel/features/admin/dashboard.dart';
import 'package:kakitravel/features/admin/locations.dart';
import 'package:kakitravel/features/admin/manage_admin.dart';
import 'package:kakitravel/features/admin/admin_shell.dart';

final appRouter = GoRouter(
  initialLocation: '/welcome',
  routes: [
    // Welcome/Auth
    GoRoute(path: '/welcome', builder: (context, state) => const Welcome()),
    GoRoute(path: '/login', builder: (context, state) => const Login()),
    GoRoute(path: '/signup', builder: (context, state) => const SignUp()),
    GoRoute(path: '/forget_password', builder: (context, state) => const ForgetPassword()),

    // User App Shell
    ShellRoute(
      builder: (context, state, child) => UserShell(child: child),
      routes: [
        GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
        GoRoute(path: '/explore', builder: (context, state) => const DiscoverScreen()),
        GoRoute(path: '/translate', builder: (context, state) => const TranslateScreen()),
        GoRoute(path: '/trips', builder: (context, state) => const Trips()),
        GoRoute(path: '/profile', builder: (context, state) => const Profile()),
      ],
    ),
    
    // Admin App Shell
    ShellRoute(
      builder: (context, state, child) => AdminShell(child: child),
      routes: [
        GoRoute(path: '/dashboard', builder: (context, state) => const Dashboard()),
        GoRoute(path: '/cities', builder: (context, state) => const Cities()),
        GoRoute(path: '/locations', builder: (context, state) => const Locations()),
        GoRoute(path: '/admin_profile', builder: (context, state) => const Profile()),
      ],
    ),

    //admin
    GoRoute(path: '/manage_admin', builder: (context, state) => const ManageAdmin()),

    // Profile & Misc
    GoRoute(path: '/edit_profile', builder: (context, state) => const EditProfile()),
    GoRoute(path: '/preferences', builder: (context, state) => const Preferences()),
    GoRoute(path: '/party', builder: (context, state) => const Party()),
    GoRoute(path: '/budget', builder: (context, state) => const Budget()),
    GoRoute(path: '/interests', builder: (context, state) => const Interests()),
    GoRoute(path: '/settings', builder: (context, state) => const Settings()),
    GoRoute(path: '/new_trip', builder: (context, state) => const NewTrip()),

    //translate
    GoRoute(path: '/translate_speech', builder: (context, state) => const TranslateSpeech()),

    //trip
    GoRoute(path: '/itinerary/:id', builder: (context, state) {
      final id = int.parse(state.pathParameters['id']!);
      return Itinerary(tripId: id);
    }),
    GoRoute(path: '/trip_map/:id', builder: (context, state) {
      final id = int.parse(state.pathParameters['id']!);
      return TripMap(tripId: id);
    }),
    GoRoute(path: '/manage_access/:id', builder: (context, state) {
      final id = int.parse(state.pathParameters['id']!);
      return ManageAccess(tripId: id);
    }),
    GoRoute(path: '/trip_public/:id', builder: (context, state) {
      final id = int.parse(state.pathParameters['id']!);
      return TripPublic(tripId: id);
    }),
    GoRoute(path: '/join/:token', builder: (context, state) {
      final token = state.pathParameters['token']!;
      return JoinTrip(token: token);
    }),

    
    // Default
    GoRoute(path: '/', redirect: (context, state) => '/welcome'),
  ],
);
