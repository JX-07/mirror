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

  Future<void> _addGalleryPhoto() async {
    final places = _tripData?['places'] as List?;
    if (places == null || places.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one place to the itinerary first.')),
      );
      return;
    }

    final ImagePicker picker = ImagePicker();
    final XFile? pickedFile = await showModalBottomSheet<XFile?>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Gallery'),
              onTap: () async {
                final file = await picker.pickImage(source: ImageSource.gallery);
                if (mounted) Navigator.pop(context, file);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded),
              title: const Text('Camera'),
              onTap: () async {
                final file = await picker.pickImage(source: ImageSource.camera);
                if (mounted) Navigator.pop(context, file);
              },
            ),
          ],
        ),
      ),
    );

    if (pickedFile == null) return;

    Map<String, dynamic>? selectedPlace;
    if (places.length == 1) {
      selectedPlace = places.first as Map<String, dynamic>;
    } else {
      selectedPlace = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Link Image to Place'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: places.length,
              itemBuilder: (context, index) {
                final p = places[index] as Map<String, dynamic>;
                return ListTile(
                  title: Text(p['location']?['location_name'] ?? 'Place ${index + 1}'),
                  onTap: () => Navigator.pop(context, p),
                );
              },
            ),
          ),
        ),
      );
    }

    if (selectedPlace != null) {
      try {
        final tripId = widget.tripId is String ? int.parse(widget.tripId) : widget.tripId;
        await TripService.uploadGalleryImage(tripId, pickedFile.path, selectedPlace['id'] as int);
        _loadTripData(); // Refresh
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload failed: $e')));
        }
      }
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Trip Gallery', style: Theme.of(context).textTheme.headlineLarge,),
                TextButton.icon(
                  onPressed: _addGalleryPhoto,
                  icon: const Icon(Icons.add_a_photo_rounded, size: 20),
                  label: const Text('Add Photo'),
                ),
              ],
            ),
            const SizedBox(height: 10,),
            if ((_tripData?['gallery'] as List?)?.isEmpty ?? true)
              Container(
                height: 120,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outline.withAlpha(30),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                  child: Text('No photos added yet'),
                ),
              )
            else
              SizedBox(
                height: 120,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: (_tripData!['gallery'] as List).length,
                  itemBuilder: (context, index) {
                    final item = (_tripData!['gallery'] as List)[index];
                    return Container(
                      width: 140,
                      margin: const EdgeInsets.only(right: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        image: DecorationImage(
                          image: NetworkImage(item['pic'] ?? ''),
                          fit: BoxFit.cover,
                        ),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 24,),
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
