import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kakitravel/core/services/trip_service.dart';

class TripPublic extends StatefulWidget {
  final dynamic tripId;
  const TripPublic({super.key, required this.tripId});

  @override
  State<TripPublic> createState() => _TripPublicState();
}

class _TripPublicState extends State<TripPublic> {
  bool isPublic = false;
  Map<String, dynamic>? _tripData;

  @override
  void initState() {
    super.initState();
    _loadTripData();
  }

  Future<void> _loadTripData() async {
    try {
      final data = await TripService.fetchPublicTripPreview(widget.tripId);
      if (mounted) {
        setState(() {
          _tripData = data;
          isPublic = data['is_public'] ?? false;
        });
      }
    } catch (e) {
      debugPrint('Error loading trip data: $e');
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
        title: const Text('Make Trip Public'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Preview of posted trip: ', style: Theme.of(context).textTheme.bodyLarge,),
            SizedBox(height: 10,),
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onPrimary,
                borderRadius: BorderRadius.circular(12),
              ),
              width: double.infinity,
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(12),
                      ),
                      child: SizedBox(
                        width: 120,
                        height: double.infinity,
                        child: Image.network(
                          _tripData?['states']?['state_pic'] ?? '',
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
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
                        child: Column(
                          spacing: 4,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(_tripData?['title'] ?? 'Trip Name', style: Theme.of(context).textTheme.headlineLarge,),
                                Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.primary,),
                              ],
                            ),
                            Text('@${_tripData?['user']?['username'] ?? 'username'}', style: Theme.of(context).textTheme.bodyLarge,),
                            Wrap(
                              spacing: 10,
                              runSpacing: 6,
                              children: [
                                //city planned
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.surface,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Theme.of(context).colorScheme.primary.withAlpha(40),
                                        blurRadius: 1,
                                        offset: const Offset(1, 1),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    spacing: 4,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.location_on_rounded, color: Theme.of(context).colorScheme.primary, size: 18,),
                                      Text(
                                        _tripData?['states']?['state_name'] ?? 'City Name',
                                        style: Theme.of(context).textTheme.bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                                //number of people
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.surface,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Theme.of(context).colorScheme.primary.withAlpha(40),
                                        blurRadius: 1,
                                        offset: const Offset(1, 1),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    spacing: 4,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.people_rounded, color: Theme.of(context).colorScheme.primary, size: 18,),
                                      Text(
                                        '${_tripData?['members_count'] ?? 0}',
                                        style: Theme.of(context).textTheme.bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                                //days
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.surface,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Theme.of(context).colorScheme.primary.withAlpha(40),
                                        blurRadius: 1,
                                        offset: const Offset(1, 1),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    spacing: 4,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.calendar_month_rounded, color: Theme.of(context).colorScheme.primary, size: 18,),
                                      Text(
                                        '${_tripData?['days'] ?? 0} Days',
                                        style: Theme.of(context).textTheme.bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                                //expense per pax
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.surface,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Theme.of(context).colorScheme.primary.withAlpha(40),
                                        blurRadius: 1,
                                        offset: const Offset(1, 1),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    spacing: 4,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.account_balance_wallet_rounded, color: Theme.of(context).colorScheme.primary, size: 18,),
                                      Text(
                                        'RM ${((_tripData?['total_expense'] ?? 0) / ((_tripData?['members_count'] ?? 0) == 0 ? 1 : _tripData!['members_count'])).round()}/pax',
                                        style: Theme.of(context).textTheme.bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          ],
                        ),
                      ),
                    )
                  ],
                ),
              ),
            ),
            SizedBox(height: 16,),
            Text('Make this trip public?', style: Theme.of(context).textTheme.headlineLarge,),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(isPublic ? Icons.public : Icons.lock_outline),
              title: const Text('Trip Visibility'),
              subtitle: Text(isPublic ? 'Everyone can see this' : 'Only members can see this'),
              trailing: Switch(
                value: isPublic,
                onChanged: (value) async {
                  setState(() => isPublic = value);
                  try {
                    final tripId = widget.tripId is String ? int.parse(widget.tripId) : widget.tripId;
                    await TripService.updateTrip(tripId, {'is_public': value});
                  } catch (e) {
                    if (mounted) {
                      setState(() => isPublic = !value);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to update: $e')),
                      );
                    }
                  }
                },
              ),
            )
          ],
        ),
      ),
    );
  }
}
