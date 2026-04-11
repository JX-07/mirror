import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MainShell extends StatelessWidget {
  final Widget child;

  const MainShell({required this.child, super.key});

  int _selectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    if (location.startsWith('/dashboard')) return 0;
    if (location.startsWith('/cities')) return 1;
    if (location.startsWith('/location')) return 2;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _selectedIndex(context);

    return Scaffold(
      body: Row(
        children: [
          // LEFT SIDEBAR
          Container(
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(color: Theme.of(context).colorScheme.outline),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 40),
            width: MediaQuery.of(context).size.width * 0.2,
            child: Column(
              children: [
                Image.asset(
                  'assets/images/logo.webp',
                  width: MediaQuery.of(context).size.width * 0.1,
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
                        onTap: () => context.go('/location'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // TOP BAR
          Expanded(
            child: Column(
              children: [
                Container(
                  height: 70,
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    children: [
                      Text(
                        'KakiTravel Admin Panel',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      ),
                      const Spacer(),
                      PopupMenuButton<String>(
                        offset: const Offset(0, 56),
                        child: Row(
                          children: const [
                            CircleAvatar(
                              radius: 18,
                              child: Icon(Icons.person),
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Admin User',
                              style: TextStyle(
                                color: Color(0xff1a4d8c),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        itemBuilder: (context) => [
                          const PopupMenuItem(value: 'profile', child: Text('User Page')),
                          const PopupMenuItem(value: 'logout', child: Text('Log out')),
                        ],
                      ),
                    ],
                  ),
                ),

                // Bottom border line
                Container(color: Theme.of(context).colorScheme.outline, height: 1.0),

                // PAGE CONTENT
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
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

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isSelected
            ? Theme.of(context).colorScheme.primary
            : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadiusGeometry.circular(16)),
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
        selected: isSelected,
        onTap: onTap,
        trailing: Icon(
          Icons.chevron_right_rounded,
          size: 18,
          color: isSelected
              ? Theme.of(context).colorScheme.onPrimary
              : Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}