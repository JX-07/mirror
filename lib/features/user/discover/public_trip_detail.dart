import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

class PublicTripDetailScreen extends StatefulWidget {
  final Map<String, dynamic> trip;

  const PublicTripDetailScreen({super.key, required this.trip});

  @override
  State<PublicTripDetailScreen> createState() => _PublicTripDetailScreenState();
}

class _PublicTripDetailScreenState extends State<PublicTripDetailScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _tripDetail;
  List<Map<String, dynamic>> _tripDays = [];

  @override
  void initState() {
    super.initState();
    _fetchTripDetail();
  }

  Future<void> _fetchTripDetail() async {
    try {
      final tripId = widget.trip['id'];

      final tripData = await Supabase.instance.client
          .from('trip')
          .select('id, title, trip_date, days, pax, likes, is_public, state, user(id, username), states(state_name, state_pic)')
          .eq('id', tripId)
          .single();

      final daysData = await Supabase.instance.client
          .from('trip_day')
          .select('id, date, no_places, trip_place(id, visit_time, remarks, transport, order, location:locations(id, location_name, description, location_pic, address, open_time, closed_time, price_range, cities(city_name)))')
          .eq('trip', tripId)
          .order('date', ascending: true);

      final List<Map<String, dynamic>> sortedDays =
      List<Map<String, dynamic>>.from(daysData);

      for (final day in sortedDays) {
        final places = day['trip_place'] as List? ?? [];
        places.sort((a, b) {
          final aOrder = a['order'] ?? 0;
          final bOrder = b['order'] ?? 0;
          return (aOrder as int).compareTo(bOrder as int);
        });
      }

      setState(() {
        _tripDetail = Map<String, dynamic>.from(tripData);
        _tripDays = sortedDays;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Fetch error: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_tripDetail == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Trip not found.')),
      );
    }

    final trip = _tripDetail!;
    final title = trip['title'] ?? 'Untitled Trip';
    final username = trip['user']?['username']?.toString() ?? '';
    final stateName = trip['states']?['state_name'] ?? '';
    final statePic = trip['states']?['state_pic']?.toString() ?? '';
    final tripDate = DateTime.tryParse(trip['trip_date'] ?? '') ?? DateTime.now();
    final formattedDate = DateFormat('dd MMMM yyyy').format(tripDate);
    final days = trip['days'] ?? 0;
    final pax = trip['pax'] ?? 0;
    final likes = trip['likes'] ?? 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: const Color(0xFF1a4d8c),
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: statePic.isNotEmpty
                  ? Image.network(
                statePic,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: const Color(0xFF1a4d8c),
                  child: const Icon(Icons.image_not_supported,
                      color: Colors.white54, size: 48),
                ),
              )
                  : Container(
                color: const Color(0xFF1a4d8c),
                child: const Icon(Icons.map_outlined,
                    color: Colors.white54, size: 64),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              transform: Matrix4.translationValues(0, -20, 0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            if (username.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                '@$username',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                            if (stateName.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  const Icon(Icons.location_on,
                                      size: 14, color: Colors.redAccent),
                                  const SizedBox(width: 4),
                                  Text(
                                    stateName,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F0FA),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.favorite,
                                size: 14, color: Colors.redAccent),
                            const SizedBox(width: 4),
                            Text(
                              '$likes',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.redAccent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _InfoChip(
                        icon: Icons.calendar_month_rounded,
                        label: formattedDate,
                      ),
                      const SizedBox(width: 12),
                      _InfoChip(
                        icon: Icons.alarm_rounded,
                        label: '$days Days',
                      ),
                      const SizedBox(width: 12),
                      _InfoChip(
                        icon: Icons.people_outline,
                        label: 'Pax $pax',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          if (_tripDays.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text(
                    'No itinerary added for this trip.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                    (context, index) {
                  final day = _tripDays[index];
                  final dayDate =
                      DateTime.tryParse(day['date'] ?? '') ?? tripDate;
                  final formattedDayDate =
                  DateFormat('EEEE, dd MMM yyyy').format(dayDate);
                  final places =
                  List<Map<String, dynamic>>.from(day['trip_place'] ?? []);

                  return Padding(
                    padding:
                    const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1a4d8c),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'Day ${index + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              formattedDayDate,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (places.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(left: 8, bottom: 8),
                            child: Text(
                              'No places added for this day.',
                              style: TextStyle(
                                  color: Colors.grey[400], fontSize: 13),
                            ),
                          )
                        else
                          ...places.asMap().entries.map((entry) {
                            final placeIndex = entry.key;
                            final place = entry.value;
                            final location = place['location'] as Map? ?? {};
                            final locationName =
                                location['location_name'] ?? 'Unknown Place';
                            final locationPic =
                                location['location_pic']?.toString() ?? '';
                            final cityName =
                                location['cities']?['city_name']?.toString() ??
                                    '';
                            final address =
                                location['address']?.toString() ?? '';
                            final visitTime =
                                place['visit_time']?.toString() ?? '';
                            final transport =
                                place['transport']?.toString() ?? '';
                            final remarks =
                                place['remarks']?.toString() ?? '';
                            final price = double.tryParse(
                                location['price_range']?.toString() ??
                                    '0') ??
                                0;
                            final priceLabel =
                            price == 0 ? 'Free' : 'RM ${price.toInt()}';

                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Column(
                                  children: [
                                    Container(
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF1a4d8c),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: Colors.white, width: 2),
                                      ),
                                      child: Center(
                                        child: Text(
                                          '${placeIndex + 1}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (placeIndex < places.length - 1)
                                      Container(
                                        width: 2,
                                        height: 80,
                                        color: Colors.grey.shade300,
                                      ),
                                  ],
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius:
                                      BorderRadius.circular(14),
                                      border: Border.all(
                                          color: Colors.grey.shade200),
                                      boxShadow: [
                                        BoxShadow(
                                          color:
                                          Colors.black.withOpacity(0.05),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        ClipRRect(
                                          borderRadius:
                                          const BorderRadius.horizontal(
                                              left: Radius.circular(14)),
                                          child: locationPic.isNotEmpty
                                              ? Image.network(
                                            locationPic,
                                            width: 80,
                                            height: 90,
                                            fit: BoxFit.cover,
                                            errorBuilder:
                                                (_, __, ___) =>
                                                _imagePh(),
                                          )
                                              : _imagePh(),
                                        ),
                                        Expanded(
                                          child: Padding(
                                            padding: const EdgeInsets.all(10),
                                            child: Column(
                                              crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  locationName,
                                                  maxLines: 1,
                                                  overflow:
                                                  TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 13,
                                                    color: Colors.black87,
                                                  ),
                                                ),
                                                if (cityName.isNotEmpty) ...[
                                                  const SizedBox(height: 2),
                                                  Row(
                                                    children: [
                                                      const Icon(
                                                          Icons.location_on,
                                                          size: 11,
                                                          color: Colors
                                                              .redAccent),
                                                      const SizedBox(width: 2),
                                                      Expanded(
                                                        child: Text(
                                                          cityName,
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: TextStyle(
                                                            fontSize: 11,
                                                            color:
                                                            Colors.grey[500],
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                                const SizedBox(height: 6),
                                                Wrap(
                                                  spacing: 6,
                                                  runSpacing: 4,
                                                  children: [
                                                    if (visitTime.isNotEmpty)
                                                      _SmallBadge(
                                                        icon: Icons
                                                            .access_time_rounded,
                                                        label: visitTime,
                                                        color: const Color(
                                                            0xFF1a4d8c),
                                                      ),
                                                    if (transport.isNotEmpty &&
                                                        transport != 'NULL')
                                                      _SmallBadge(
                                                        icon: Icons
                                                            .directions_rounded,
                                                        label: transport,
                                                        color: Colors
                                                            .orange.shade700,
                                                      ),
                                                    _SmallBadge(
                                                      icon: price == 0
                                                          ? Icons.money_off
                                                          : Icons
                                                          .attach_money_rounded,
                                                      label: priceLabel,
                                                      color: price == 0
                                                          ? Colors.green.shade700
                                                          : const Color(
                                                          0xFF1a4d8c),
                                                    ),
                                                  ],
                                                ),
                                                if (remarks.isNotEmpty &&
                                                    remarks != 'NULL' &&
                                                    remarks != 'EMPTY') ...[
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    remarks,
                                                    maxLines: 2,
                                                    overflow:
                                                    TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      color: Colors.grey[500],
                                                      fontStyle:
                                                      FontStyle.italic,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }),
                      ],
                    ),
                  );
                },
                childCount: _tripDays.length,
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  Widget _imagePh() => Container(
    width: 80,
    height: 90,
    color: Colors.grey[200],
    child: const Icon(Icons.image_not_supported,
        color: Colors.grey, size: 20),
  );
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: const Color(0xFF1a4d8c)),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: Color(0xFF1a4d8c),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _SmallBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _SmallBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
