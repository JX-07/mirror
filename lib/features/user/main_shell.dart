import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class MainShell extends StatelessWidget {
  final Widget child;

  const MainShell({required this.child, super.key});

  int _selectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    if (location.startsWith('/explore')) return 1;
    if (location.startsWith('/trips')) return 2;
    if (location.startsWith('/translate')) return 3;
    if (location.startsWith('/profile')) return 4;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex(context),
        onDestinationSelected: (i) {
          switch (i) {
            case 0:
              context.go('/home');
            case 1:
              context.go('/explore');
            case 2:
              context.go('/trips');
            case 3:
              context.go('/translate');
            case 4:
              context.go('/profile');
          }
        },
        labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
        destinations: [
          NavigationDestination(
            icon: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Icon(Icons.home_rounded),
            ),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Icon(Icons.explore_rounded),
            ),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Icon(Icons.luggage_rounded),
            ),
            label: 'Trips',
          ),
          NavigationDestination(
            icon: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Icon(Icons.translate_rounded),
            ),
            label: 'Translate',
          ),
          NavigationDestination(
            icon: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Icon(Icons.person_rounded),
            ),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
