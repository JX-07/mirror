import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kakitravel/core/services/auth_service.dart';
import 'package:kakitravel/core/services/supabase_service.dart';
import 'package:intl/intl.dart';

class Trips extends StatefulWidget {
  const Trips({super.key});

  @override
  State<Trips> createState() => _TripsState();
}

class _TripsState extends State<Trips> {
  int _selected = 0;
  bool _isLoading = true;
  List<Map<String, dynamic>> _allTrips = [];

  @override
  void initState() {
    super.initState();
    _fetchTrips();
  }

  Future<void> _fetchTrips() async {
    setState(() => _isLoading = true);
    try {
      final userId = AuthService.currentUserId;
      if (userId == null) return;

      // 1. Get trips I OWN
      final ownedTrips = await SupabaseService.client
          .from('trip')
          .select('*, states(state_name, state_pic)')
          .eq('user', userId);

      // 2. Get trips where I am a MEMBER
      final memberResponse = await SupabaseService.client
          .from('trip_members')
          .select('trip:trip(*, states(state_name, state_pic))')
          .eq('user', userId);

      // 3. Extract trips from membership response
      final memberTrips = memberResponse.map((m) => m['trip']).toList();

      setState(() {
        // Combine both lists
        final combined = [...ownedTrips, ...memberTrips];

        // Remove any potential duplicates by ID
        final ids = <dynamic>{};
        _allTrips = combined
            .where((t) => ids.add(t['id']))
            .toList()
            .cast<Map<String, dynamic>>();

        _allTrips.sort((a, b) => b['trip_date'].compareTo(a['trip_date']));
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error: $e');
      setState(() => _isLoading = false);
    }
  }

  List<Map<String, dynamic>> get _filteredTrips {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return _allTrips.where((trip) {
      final tripDate = DateTime.parse(trip['trip_date']);
      final days = trip['days'] ?? 0;
      final endDate = tripDate.add(Duration(days: days));

      // User logic:
      // Active: date + days > current date
      // Passed: date + days <= current date
      final bool isPassed = endDate.isBefore(today) || endDate.isAtSameMomentAs(today);

      if (_selected == 0) {
        return !isPassed; // Active
      } else {
        return isPassed; // Passed
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        child: Column(
          spacing: 16,
          children: [
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.outline.withAlpha(95),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selected = 0),
                      child: AnimatedContainer(
                        duration: Duration(milliseconds: 200),
                        padding: EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _selected == 0
                              ? Theme.of(context).colorScheme.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          "Active",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _selected == 0
                                ? Theme.of(context).colorScheme.onPrimary
                                : Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selected = 1),
                      child: AnimatedContainer(
                        duration: Duration(milliseconds: 200),
                        padding: EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _selected == 1
                              ? Theme.of(context).colorScheme.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          "Passed",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _selected == 1
                                ? Theme.of(context).colorScheme.onPrimary
                                : Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_filteredTrips.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 80),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.map_outlined,
                      size: 80,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "No trips have been created yet. Create one now!",
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _filteredTrips.length,
                itemBuilder: (context, index) {
                  final trip = _filteredTrips[index];
                  final stateName = trip['states']?['state_name'] ?? 'Unknown State';
                  final tripDate = DateTime.parse(trip['trip_date']);
                  final formattedDate = DateFormat('dd MMMM yyyy').format(tripDate);
                  final statePic = trip['states']?['state_pic'];

                  return Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    shadowColor: Theme.of(context).colorScheme.outline,
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(16),
                          ),
                          child: SizedBox(
                            height: 180,
                            width: double.infinity,
                            child: Image.network(
                              statePic,
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return const Center(child: CircularProgressIndicator());
                              },
                              errorBuilder: (context, error, stackTrace) => Container(
                                color: Theme.of(context).colorScheme.outline.withAlpha(50),
                                child: const Icon(Icons.broken_image, size: 40),
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 18,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 8,
                            children: [
                              Text(
                                trip['title'] ?? 'Untitled Trip',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                stateName.trim(),
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                              Row(
                                spacing: 18,
                                children: [
                                  Row(
                                    spacing: 8,
                                    children: [
                                      Icon(
                                        Icons.calendar_month_rounded,
                                        color: Theme.of(context).colorScheme.primary,
                                        size: 18,
                                      ),
                                      Text(
                                        formattedDate,
                                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                          color: Theme.of(context).colorScheme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    spacing: 8,
                                    children: [
                                      Icon(
                                        Icons.alarm_rounded,
                                        color: Theme.of(context).colorScheme.primary,
                                        size: 18,
                                      ),
                                      Text(
                                        '${trip['days']} Days',
                                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                          color: Theme.of(context).colorScheme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      context.push('/itinerary/${trip['id']}');
                                    },
                                    label: const Text('View Details'),
                                    iconAlignment: IconAlignment.end,
                                    icon: const Icon(Icons.chevron_right_rounded),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          context.push('/new_trip');
        },
        child: Icon(Icons.add_rounded, size: 26),
      ),
    );
  }
}
