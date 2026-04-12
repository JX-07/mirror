import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kakitravel/core/services/preference_service.dart';

class Budget extends StatefulWidget {
  const Budget({super.key});

  @override
  State<Budget> createState() => _BudgetState();
}

class _BudgetState extends State<Budget> {
  final PreferenceService _preferenceService = PreferenceService();
  String? _selectedBudget;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchBudget();
  }

  Future<void> _fetchBudget() async {
    setState(() => _isLoading = true);
    try {
      final pref = await _preferenceService.getUserPreference();
      if (pref != null) {
        setState(() {
          _selectedBudget = pref['budget'];
        });
      }
    } catch (e) {
      debugPrint('Error fetching budget: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateBudget(String budget) async {
    setState(() => _selectedBudget = budget);
    try {
      await _preferenceService.updateBudget(budget);
    } catch (e) {
      debugPrint('Error updating budget: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update budget preference')),
        );
      }
    }
  }

  Widget _buildBudgetTile({
    required String value,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final isSelected = _selectedBudget == value;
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
      onTap: () => _updateBudget(value),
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
        title: const Text('Budget'),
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
                'Choose a spending style that fits your plan.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            _buildBudgetTile(
              value: 'Economy',
              title: 'Economy',
              subtitle: 'Smart and cost-effective travel.',
              icon: Icons.savings_rounded,
            ),
            _buildBudgetTile(
              value: 'Standard',
              title: 'Standard',
              subtitle: 'Balanced comfort and price.',
              icon: Icons.account_balance_wallet_rounded,
            ),
            _buildBudgetTile(
              value: 'Luxury',
              title: 'Luxury',
              subtitle: 'Extra comfort and amenities.',
              icon: Icons.diamond_rounded,
            ),
            _buildBudgetTile(
              value: 'Flexible',
              title: 'Flexible',
              subtitle: 'No specific budget preference.',
              icon: Icons.all_inclusive_rounded,
            ),
          ],
        ),
      ),
    );
  }
}