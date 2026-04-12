import 'package:flutter/material.dart';
import 'package:kakitravel/core/services/auth_service.dart';

class Profile extends StatefulWidget {
  const Profile({super.key});

  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  final Map<String, dynamic>? user = AuthService.currentUserData;

  @override
  Widget build(BuildContext context) {
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('No user logged in')),
      );
    }

    final String username = user!['username'] ?? 'User';
    final String? fullName = user!['full_name'];
    final String? profilePic = user!['profile_picture'];

    return Scaffold(
      appBar: AppBar(),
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
                  'User',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
            InkWell(
              onTap: () {},
              borderRadius: BorderRadius.circular(16),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  spacing: 4,
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundImage: (profilePic != null && profilePic.isNotEmpty)
                          ? NetworkImage(profilePic)
                          : const AssetImage('assets/images/default_profile.png') as ImageProvider,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fullName ?? username,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '@$username',
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, size: 18),
                  ],
                ),
              ),
            ),
            Divider(),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              leading: Icon(Icons.tune_rounded),
              title: Text(
                'Travel Preferences',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              trailing: Icon(Icons.chevron_right_rounded),
              onTap: () {},
            ),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              leading: Icon(Icons.settings_rounded),
              title: Text(
                'Settings',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              trailing: Icon(Icons.chevron_right_rounded),
              onTap: () {},
            ),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              leading: Icon(Icons.exit_to_app_rounded),
              title: Text(
                'Logout',
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
              trailing: Icon(Icons.chevron_right_rounded),
              iconColor: Theme.of(context).colorScheme.error,
              onTap: () {},
            ),
          ],
        ),
      ),
    );
  }
}
