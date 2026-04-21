import 'package:flutter/material.dart';
import 'package:kakitravel/core/services/trip_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LocationDetailScreen extends StatefulWidget {
  final Map<String, dynamic> location;
  const LocationDetailScreen({super.key, required this.location});

  @override
  State<LocationDetailScreen> createState() => _LocationDetailScreenState();
}

class _LocationDetailScreenState extends State<LocationDetailScreen> {
  bool _isAdding = false;

  String _formatTime(dynamic timeString) {
    if (timeString == null || timeString.toString().isEmpty) return 'N/A';
    try {
      final parts = timeString.toString().split(':');
      int hour = int.parse(parts[0]);
      final minute = parts[1];
      String period = hour >= 12 ? 'PM' : 'AM';
      if (hour > 12) hour -= 12;
      if (hour == 0) hour = 12;
      return "$hour${minute == '00' ? '' : ':$minute'} $period";
    } catch (e) {
      return timeString.toString();
    }
  }

  String _formatPrice(dynamic price) {
    if (price == null ||
        price.toString() == '0' ||
        price.toString().isEmpty) {
      return 'Free';
    }
    return 'RM ${double.tryParse(price.toString())?.toStringAsFixed(0) ?? price}';
  }

  Future<void> _showAddtoTripSheet() async {
    setState(() => _isAdding = true);
    final trips = await TripService.fetchManageableTrips();
    setState(() => _isAdding = false);

    if (mounted) {
      if (trips.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No manageable trips found. Build one first!')),
        );
        return;
      }

      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (ctx) => _TripSelectSheet(
          trips: trips,
          locationId: widget.location['id'],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.location['location_name'] ?? 'Unknown Location';
    final cityName =
        widget.location['cities']?['city_name']?.toString() ?? 'No City';
    final description =
        widget.location['description'] ?? 'No description available.';
    final imageUrl = widget.location['location_pic']?.toString() ?? '';
    final address = widget.location['address']?.toString() ?? '';
    final openTime = widget.location['open_time'];
    final closedTime = widget.location['closed_time'];
    final priceRange = widget.location['price_range'];
    final priceLabel = _formatPrice(priceRange);

    final List<Map<String, dynamic>> tagDetails =
    (widget.location['location_tags'] as List? ?? [])
        .map<Map<String, dynamic>>((entry) => {
      'name': entry['interests']?['name']?.toString() ?? '',
      'image': entry['interests']?['image']?.toString() ?? '',
    })
        .where((t) => t['name']!.isNotEmpty)
        .toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          // Hero Image AppBar
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: Colors.white,
            elevation: 0,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: CircleAvatar(
                backgroundColor: Colors.white,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new,
                      size: 16, color: Color(0xFF1a4d8c)),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: imageUrl.isNotEmpty
                  ? Image.network(imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      Container(color: Colors.grey[200]))
                  : Container(color: Colors.grey[200]),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name
                  Text(name,
                      style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1a4d8c))),
                  const SizedBox(height: 6),

                  // City
                  Row(
                    children: [
                      const Icon(Icons.location_on,
                          size: 15, color: Colors.blueGrey),
                      const SizedBox(width: 4),
                      Text(cityName,
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: Colors.blueGrey)),
                    ],
                  ),

                  // Tags
                  if (tagDetails.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: tagDetails
                          .map((t) => _TagChip(
                          label: t['name']!,
                          imageUrl: t['image']!))
                          .toList(),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // ── Price + Hours row ──────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: _InfoCard(
                          icon: Icons.attach_money_rounded,
                          iconColor: priceLabel == 'Free'
                              ? Colors.green
                              : const Color(0xFF1a4d8c),
                          label: 'Entry Fee',
                          value: priceLabel,
                          valueColor: priceLabel == 'Free'
                              ? Colors.green
                              : const Color(0xFF1a4d8c),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _InfoCard(
                          icon: Icons.access_time_rounded,
                          iconColor: const Color(0xFF1a4d8c),
                          label: 'Hours',
                          value:
                          '${_formatTime(openTime)} – ${_formatTime(closedTime)}',
                        ),
                      ),
                    ],
                  ),

                  // ── Address (full width) ───────────────────
                  if (address.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.place_rounded,
                              size: 18, color: Colors.redAccent),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                const Text('Address',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey,
                                        fontWeight: FontWeight.w500)),
                                const SizedBox(height: 3),
                                Text(address,
                                    style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.black87,
                                        height: 1.4)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // Add to Trip button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isAdding ? null : _showAddtoTripSheet,
                      icon: _isAdding
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.add_rounded, size: 20),
                      label: const Text('Add to Trip',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1a4d8c),
                        foregroundColor: Colors.white,
                        padding:
                        const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 16),

                  // About
                  const Text('About',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Text(description,
                      style: const TextStyle(
                          fontSize: 15,
                          color: Colors.black87,
                          height: 1.6)),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TripSelectSheet extends StatefulWidget {
  final List<Map<String, dynamic>> trips;
  final int locationId;

  const _TripSelectSheet({required this.trips, required this.locationId});

  @override
  State<_TripSelectSheet> createState() => _TripSelectSheetState();
}

class _TripSelectSheetState extends State<_TripSelectSheet> {
  bool _isSaving = false;

  Future<void> _addToTrip(Map<String, dynamic> trip) async {
    setState(() => _isSaving = true);
    try {
      final tripId = trip['id'];
      
      // 1. Get days for this trip
      final days = await Supabase.instance.client
          .from('trip_day')
          .select('id, date')
          .eq('trip', tripId)
          .order('date', ascending: true);
      
      if (days.isEmpty) throw 'This trip has no days defined.';

      // Adding to Day 1 by default, or could let them pick
      final dayId = days.first['id'];

      // 2. Get current max order
      final currentPlaces = await TripService.getPlaces(tripId, 1);
      final nextOrder = currentPlaces.isEmpty ? 1 : currentPlaces.length + 1;

      // 3. Add place
      await TripService.addPlace(
        dayId: dayId,
        locationId: widget.locationId,
        order: nextOrder,
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Added to ${trip['title']}!')),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Select a Trip', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          if (_isSaving)
            const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
          else
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.4),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: widget.trips.length,
                itemBuilder: (context, index) {
                  final item = widget.trips[index];
                  final trip = item['trip'];
                  return ListTile(
                    leading: const Icon(Icons.trip_origin_rounded, color: Color(0xFF1a4d8c)),
                    title: Text(trip['title'] ?? 'Untitled'),
                    subtitle: Text(trip['states']?['state_name'] ??''),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _addToTrip(trip),
                  );
                },
              ),
            ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ─── Info Card ──────────────────────────────────────
class _InfoCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 11,
                        color: Colors.grey,
                        fontWeight: FontWeight.w500)),
                const SizedBox(height: 3),
                Text(value,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: valueColor ?? Colors.black87)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Tag Chip ───────────────────────────────────────
class _TagChip extends StatelessWidget {
  final String label;
  final String imageUrl;
  const _TagChip({required this.label, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F0FA),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFBDD3F0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (imageUrl.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Image.network(imageUrl,
                  width: 16,
                  height: 16,
                  errorBuilder: (_, __, ___) =>
                  const SizedBox.shrink()),
            ),
          Text(label,
              style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF1a4d8c),
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}