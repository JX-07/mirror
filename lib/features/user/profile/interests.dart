import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kakitravel/core/services/preference_service.dart';

class Interests extends StatefulWidget {
  const Interests({super.key});

  @override
  State<Interests> createState() => _InterestsState();
}

class _InterestsState extends State<Interests> {
  final PreferenceService _preferenceService = PreferenceService();
  List<Map<String, dynamic>> _allInterests = [];
  List<int> _userInterestIds = [];
  int? _preferenceId;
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
      final all = await _preferenceService.getAllInterests();

      if (pref != null) {
        _preferenceId = pref['id'];
        final userInts = await _preferenceService.getUserInterestIds(_preferenceId!);
        if (mounted) {
          setState(() {
            _userInterestIds = userInts;
            _allInterests = all;
            _isLoading = false;
          });
        }
      } else {
         if (mounted) {
          setState(() {
            _allInterests = all;
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching interests: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleInterest(int interestId) async {
    if (_preferenceId == null) {
       // Should not happen as pref is created if null, but safety first
       final pref = await _preferenceService.getUserPreference();
       if (pref != null) _preferenceId = pref['id'];
       else return;
    }

    // Optimistic UI update
    setState(() {
      if (_userInterestIds.contains(interestId)) {
        _userInterestIds.remove(interestId);
      } else {
        _userInterestIds.add(interestId);
      }
    });

    try {
      await _preferenceService.toggleInterest(_preferenceId!, interestId);
    } catch (e) {
      debugPrint('Error toggling interest: $e');
      // Revert or refresh on error
      _fetchData();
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
        title: const Text('Interests'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Padding(
                    padding: const EdgeInsets.only(left: 8.0, bottom: 20),
                    child: Text(
                      'Select your travel preferences for personalised suggestions.',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.blue.shade900,
                      ),
                    ),
                  ),
                  if (_allInterests.isEmpty)
                    const Center(child: Text("No interests found in database.")),
                  Wrap(
                    spacing: 22,
                    runSpacing: 18,
                    children: _allInterests.map((interest) {
                      final id = interest['id'] as int;
                      final isSelected = _userInterestIds.contains(id);
                      final imageUrl = interest['image'] as String?;

                      return InkWell(
                        onTap: () => _toggleInterest(id),
                        borderRadius: BorderRadius.circular(12),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onPrimary,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Theme.of(context).colorScheme.primary.withAlpha(40),
                                blurRadius: 2,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (imageUrl != null && imageUrl.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8.0),
                                  child: Image.network(
                                    imageUrl,
                                    width: 24,
                                    height: 24,
                                    errorBuilder: (context, error, stackTrace) =>
                                      const Icon(Icons.broken_image, size: 20),
                                  ),
                                ),
                              Text(
                                interest['name'] ?? '',
                                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                  color: isSelected ? Theme.of(context).colorScheme.onPrimary : Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
    );
  }
}


