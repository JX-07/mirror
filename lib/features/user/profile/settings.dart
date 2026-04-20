import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kakitravel/core/theme/app_theme.dart';
import 'package:kakitravel/core/services/auth_service.dart';

class Settings extends StatefulWidget {
  const Settings({super.key});

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  final AuthService _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: TextButton(
          onPressed: () => context.pop(),
          child: const Icon(Icons.chevron_left_rounded, size: 28),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        child: Column(
          spacing: 10,
          children: [
            ValueListenableBuilder<ThemeMode>(
              valueListenable: AppTheme.themeNotifier,
              builder: (context, currentMode, _) {
                final bool isDark = currentMode == ThemeMode.dark;
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: const Icon(Icons.invert_colors_on_rounded),
                  title: Text(
                    'Switch Theme',
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  trailing: Switch(
                    value: isDark,
                    onChanged: (bool value) {
                      AppTheme.themeNotifier.value =
                          value ? ThemeMode.dark : ThemeMode.light;
                    },
                  ),
                  onTap: () {
                    AppTheme.themeNotifier.value =
                        isDark ? ThemeMode.light : ThemeMode.dark;
                  },
                );
              },
            ),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              leading: const Icon(Icons.no_accounts_rounded),
              title: Text(
                'Delete Account',
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              iconColor: Theme.of(context).colorScheme.error,
              onTap: () {
                showDialog(
                  context: context,
                  builder: (BuildContext context) {
                    return AlertDialog(
                      title: const Text('Delete Account'),
                      content: const Text(
                        'Are you sure you want to delete your account? This action is permanent and cannot be undone.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => context.pop(),
                          child: Text(
                            'Cancel',
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            try {
                              await _authService.deleteAccount();
                              if (context.mounted) {
                                context.pop(); // Close dialog
                                context.go('/welcome');
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Error deleting account: $e')),
                                );
                              }
                            }
                          },
                          child: Text(
                            'Delete',
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
