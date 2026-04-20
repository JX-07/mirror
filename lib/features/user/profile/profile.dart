import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kakitravel/core/services/auth_service.dart';

class Profile extends StatefulWidget {
  const Profile({super.key});

  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  final AuthService _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    final String? userId = AuthService.currentUserId;

    if (userId == null) {
      return const Scaffold(body: Center(child: Text('No user session found')));
    }

    return Scaffold(
      body: FutureBuilder<Map<String, dynamic>>(
        future: _authService.getUserById(userId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return const Center(child: Text('Error loading profile'));
          }

          final user = snapshot.data!;
          // Cache locally for other screens
          AuthService.currentUserData = user;

          final bool isAdmin = user['is_admin'] == true;
          final String username = user['username'] ?? 'User';
          final String? name = user['name'];
          final String? profilePic = user['profile_pic'];

          return Scaffold(
            appBar: isAdmin ? null : AppBar(),
            body: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              child: Column(
                spacing: 10,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: SizedBox(
                      width: double.infinity,
                      child: Text(
                        isAdmin ? 'Admin' : 'User',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () async {
                      await context.push('/edit_profile');
                      if (mounted) {
                        setState(() {});
                      }
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        spacing: 18,
                        children: [
                          CircleAvatar(
                            radius: 40,
                            backgroundImage:
                                (profilePic != null && profilePic.isNotEmpty)
                                ? NetworkImage(profilePic)
                                : const AssetImage(
                                        'assets/images/default_profile.png',
                                      )
                                      as ImageProvider,
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (name == null || name.isEmpty) ? username : name,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                Text(
                                  '@$username',
                                  style: Theme.of(context).textTheme.bodyLarge,
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, size: 24),
                        ],
                      ),
                    ),
                  ),
                  const Divider(),
                  if (isAdmin)
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      leading: const Icon(Icons.admin_panel_settings_rounded),
                      title: Text(
                        'Manage Admins',
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        context.push('/manage_admin');
                      },
                    ),
                  if (!isAdmin)
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      leading: const Icon(Icons.tune_rounded),
                      title: Text(
                        'Travel Preferences',
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        context.push('/preferences');
                      },
                    ),
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    leading: const Icon(Icons.settings_rounded),
                    title: Text(
                      'Settings',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      context.push('/manage_admin');
                    },
                  ),
                  if (!isAdmin)
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      leading: const Icon(Icons.exit_to_app_rounded),
                      title: Text(
                        'Logout',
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
                              title: const Text('Logout'),
                              content: const Text('Are you sure you want to log out?'),
                              actions: [
                                TextButton(
                                  onPressed: () => context.pop(), // close popup
                                  child: Text('Cancel', style: Theme.of(context).textTheme.bodyLarge,),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    await _authService.logOut();
                                    if (context.mounted) {
                                      context.pop();
                                      context.go('/login');
                                    }
                                  },
                                  child: Text(
                                    'Logout',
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
        },
      ),
    );
  }
}
