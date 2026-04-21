import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kakitravel/core/services/auth_service.dart';

class AdminShell extends StatelessWidget {
  final Widget child;

  const AdminShell({required this.child, super.key});

  int _selectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    if (location.startsWith('/dashboard')) return 0;
    if (location.startsWith('/cities')) return 1;
    if (location.startsWith('/locations')) return 2;
    if (location.startsWith('/admin_profile')) return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _selectedIndex(context);
    final AuthService authService = AuthService();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: Builder(
          builder: (context) {
            return InkWell(
              customBorder: const CircleBorder(),
              onTap: Scaffold.of(context).openDrawer,
              child: const Icon(Icons.menu_rounded),
            );
          },
        ),
      ),
      drawer: Drawer(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 40),
          child: Column(
            children: [
              Image.asset(
                'assets/images/logo.webp',
                width: MediaQuery.of(context).size.width * 0.4,
              ),
              const Divider(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  children: [
                    _buildDestination(
                      context: context,
                      index: 0,
                      selectedIndex: selectedIndex,
                      label: 'Dashboard',
                      icon: Icons.dashboard_rounded,
                      onTap: () => context.go('/dashboard'),
                    ),
                    _buildDestination(
                      context: context,
                      index: 1,
                      selectedIndex: selectedIndex,
                      label: 'Cities',
                      icon: Icons.location_city_rounded,
                      onTap: () => context.go('/cities'),
                    ),
                    _buildDestination(
                      context: context,
                      index: 2,
                      selectedIndex: selectedIndex,
                      label: 'Location',
                      icon: Icons.location_on_rounded,
                      onTap: () => context.go('/locations'),
                    ),
                    _buildDestination(
                      context: context,
                      index: 3,
                      selectedIndex: selectedIndex,
                      label: 'Profile',
                      icon: Icons.person_rounded,
                      onTap: () => context.go('/admin_profile'),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Material(
                        borderRadius: BorderRadius.circular(16),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          leading: const Icon(Icons.exit_to_app_rounded, size: 25),
                          title: Text(
                            'Logout',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                          iconColor: Theme.of(context).colorScheme.error,
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (BuildContext context) {
                                return AlertDialog(
                                  title: const Text('Logout'),
                                  content: const Text(
                                    'Are you sure you want to log out?',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => context.pop(),
                                      // close popup
                                      child: Text(
                                        'Cancel',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodyLarge,
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () async {
                                        await authService.logOut();
                                        if (context.mounted) {
                                          context.pop();
                                          context.go('/login');
                                        }
                                      },
                                      child: Text(
                                        'Logout',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelLarge
                                            ?.copyWith(
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.error,
                                            ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      body: child,
    );
  }

  Widget _buildDestination({
    required BuildContext context,
    required int index,
    required int selectedIndex,
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final isSelected = selectedIndex == index;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Material(
        color: isSelected
            ? Theme.of(context).colorScheme.primary
            : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: onTap,
          selected: isSelected,
          mouseCursor: SystemMouseCursors.click,
          leading: Icon(
            icon,
            size: 25,
            color: isSelected
                ? Theme.of(context).colorScheme.onPrimary
                : Theme.of(context).colorScheme.primary,
          ),
          title: Text(
            label,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: isSelected
                  ? Theme.of(context).colorScheme.onPrimary
                  : Theme.of(context).colorScheme.primary,
            ),
          ),
          trailing: Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: isSelected
                ? Theme.of(context).colorScheme.onPrimary
                : Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

