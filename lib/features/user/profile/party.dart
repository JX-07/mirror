import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kakitravel/core/services/preference_service.dart';

class Party extends StatefulWidget {
  const Party({super.key});

  @override
  State<Party> createState() => _PartyState();
}

class _PartyState extends State<Party> {
  final PreferenceService _preferenceService = PreferenceService();
  String? _selectedParty;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchParty();
  }

  Future<void> _fetchParty() async {
    setState(() => _isLoading = true);
    try {
      final pref = await _preferenceService.getUserPreference();
      if (pref != null) {
        setState(() {
          _selectedParty = pref['party'];
        });
      }
    } catch (e) {
      debugPrint('Error fetching party: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateParty(String party) async {
    setState(() => _selectedParty = party);
    try {
      await _preferenceService.updateParty(party);
    } catch (e) {
      debugPrint('Error updating party: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update party preference')),
        );
      }
    }
  }


  Widget _buildPartyTile({
    required String value,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final isSelected = _selectedParty == value;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
      tileColor: isSelected ? colorScheme.primary : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isSelected
            ? BorderSide.none
            : BorderSide(color: colorScheme.outline),
      ),
      title: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: 12,
        children: [
          Icon(
            icon,
            size: 28,
            color: isSelected ? colorScheme.onPrimary : null,
          ),
          Text(
            title,
            style: theme.textTheme.headlineLarge?.copyWith(
              color: isSelected ? colorScheme.onPrimary : null,
            ),
          )
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 16.0),
        child: Text(
          subtitle,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: isSelected ? colorScheme.onPrimary : null,
          ),
        ),
      ),
      onTap: () => _updateParty(value),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: TextButton(
          onPressed: () => context.pop(),
          child: const Icon(Icons.chevron_left_rounded, size: 28),
        ),
        title: const Text('Party'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 8.0),
                    child: Text(
                      'Select who you are travelling with.',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                  _buildPartyTile(
                    value: 'Only Me',
                    title: 'Only Me',
                    subtitle: 'Time to reconnect with yourself.',
                    icon: Icons.person_rounded,
                  ),
                  _buildPartyTile(
                    value: 'Couple',
                    title: 'Couple',
                    subtitle: 'Romantic escapes for just two.',
                    icon: Icons.people_rounded,
                  ),
                  _buildPartyTile(
                    value: 'Family',
                    title: 'Family',
                    subtitle: 'Cherishing moments together.',
                    icon: Icons.family_restroom_outlined,
                  ),
                  _buildPartyTile(
                    value: 'Friends',
                    title: 'Friends',
                    subtitle: 'Adventures with the squad.',
                    icon: Icons.groups_rounded,
                  ),
                ],
              )),
    );
  }
}
