import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kakitravel/core/services/preference_service.dart';

class Preferences extends StatefulWidget {
  const Preferences({super.key});

  @override
  State<Preferences> createState() => _PreferencesState();
}

class _PreferencesState extends State<Preferences> {
  final PreferenceService _preferenceService = PreferenceService();
  Map<String, dynamic>? _userPreference;
  List<Map<String, dynamic>> _userInterests = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final pref = await _preferenceService.getUserPreference();
      if (pref != null) {
        _userPreference = pref;
        final interests = await _preferenceService.getUserInterests(pref['id']);
        if (mounted) {
          setState(() {
            _userInterests = interests;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching preferences: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: TextButton(
          onPressed: () => context.pop(),
          child: const Icon(Icons.chevron_left_rounded, size: 28),
        ),
        title: const Text('Edit Preferences'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _fetchData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 10,
                ),
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      title: Row(
                        spacing: 16,
                        children: [
                          const Icon(Icons.people_rounded, size: 28),
                          Text(
                            'Party',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 16.0),
                        child: Text(
                          (_userPreference?['party'] != null &&
                                  _userPreference!['party'].isNotEmpty)
                              ? _userPreference!['party']
                              : "You haven't set anything yet",
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        size: 24,
                      ),
                      onTap: () async {
                        await context.push('/party');
                        _fetchData();
                      },
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      title: Row(
                        spacing: 16,
                        children: [
                          const Icon(
                            Icons.account_balance_wallet_rounded,
                            size: 28,
                          ),
                          Text(
                            'Budget',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 16.0),
                        child: Text(
                          (_userPreference?['budget'] != null &&
                                  _userPreference!['budget'].isNotEmpty)
                              ? _userPreference!['budget']
                              : "You haven't set anything yet",
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        size: 24,
                      ),
                      onTap: () async {
                        await context.push('/budget');
                        _fetchData();
                      },
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      title: Row(
                        spacing: 16,
                        children: [
                          const Icon(Icons.favorite_rounded, size: 28),
                          Text(
                            'Interests',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 16.0),
                        child: _userInterests.isEmpty
                            ? Text(
                                "You haven't set anything yet",
                                style: Theme.of(context).textTheme.bodyLarge,
                              )
                            : Wrap(
                                spacing: 12, // Gap between tags
                                runSpacing: 12, // Gap between lines
                                children: _userInterests.map((interest) {
                                  final imageUrl = interest['image'] as String?;
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onPrimary,
                                      borderRadius: BorderRadius.circular(12),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.primary.withAlpha(40),
                                          blurRadius: 2,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (imageUrl != null &&
                                            imageUrl.isNotEmpty)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              right: 8.0,
                                            ),
                                            child: Image.network(
                                              imageUrl,
                                              width: 24,
                                              height: 24,
                                              errorBuilder: (context, error, stackTrace,) =>
                                                const Icon(Icons.broken_image, size: 20,),
                                            ),
                                          ),
                                        Text(
                                          interest['name'] ?? '',
                                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                            color: Theme.of(context).colorScheme.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        size: 24,
                      ),
                      onTap: () async {
                        await context.push('/interests');
                        _fetchData();
                      },
                    ),
                    const Divider(),
                  ],
                ),
              ),
            ),
    );
  }
}
