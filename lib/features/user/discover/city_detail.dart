import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:kakitravel/features/user/discover/popular_place.dart';
import 'package:kakitravel/features/user/discover/location_detail.dart';
import 'package:kakitravel/features/user/discover/public_trip_detail.dart';
import 'package:kakitravel/features/user/trips/new_trip.dart';

class CityDetailScreen extends StatefulWidget {
  final Map<String, dynamic> city;
  const CityDetailScreen({super.key, required this.city});

  @override
  State<CityDetailScreen> createState() => _CityDetailScreenState();
}

class _CityDetailScreenState extends State<CityDetailScreen> {
  List<Map<String, dynamic>> _popularLocations = [];
  List<Map<String, dynamic>> _otherCities = [];
  List<Map<String, dynamic>> _relatedTrips = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchRelatedData();
  }

  Future<void> _fetchRelatedData() async {
    try {
      final cityId = widget.city['id'];
      debugPrint("=== Fetching data for city id: $cityId ===");

      // ── 1. Resolve state ID ────────────────────────────
      int? stateId;
      final stateRaw = widget.city['states'];
      if (stateRaw is Map && stateRaw['id'] != null) {
        stateId = stateRaw['id'] as int?;
      } else {
        try {
          final cityRow = await Supabase.instance.client
              .from('cities')
              .select('id, states(id, state_name)')
              .eq('id', cityId)
              .single();
          stateId = cityRow['states']?['id'] as int?;
          debugPrint("Resolved stateId: $stateId");
        } catch (e) {
          debugPrint("State resolve error: $e");
        }
      }

      // ── 2. Popular locations ───────────────────────────
      // IMPORTANT: Check your exact column name in Supabase
      // Your locations table has 'City' (capital C) as int8 FK
      List<Map<String, dynamic>> locs = [];
      try {
        final locsRaw = await Supabase.instance.client
            .from('locations')
            .select(
            'id, location_name, description, location_pic, price_range, address, open_time, closed_time, cities(id, city_name), location_tags(interests(id, name, image))')
            .eq('City', cityId); // ← capital C matches your DB column
        locs = List<Map<String, dynamic>>.from(locsRaw);
        debugPrint("Found ${locs.length} locations for city $cityId");
      } catch (e) {
        debugPrint("Locations fetch error: $e");
        // Try lowercase if capital fails
        try {
          final locsRaw = await Supabase.instance.client
              .from('locations')
              .select(
              'id, location_name, description, location_pic, price_range, address, open_time, closed_time, cities(id, city_name), location_tags(interests(id, name, image))')
              .eq('city', cityId);
          locs = List<Map<String, dynamic>>.from(locsRaw);
          debugPrint("Found ${locs.length} locations (lowercase city)");
        } catch (e2) {
          debugPrint("Locations fetch error (lowercase): $e2");
        }
      }

      // ── 3. Other cities ────────────────────────────────
      List<Map<String, dynamic>> cities = [];
      try {
        final citiesRaw = await Supabase.instance.client
            .from('cities')
            .select('id, city_name, city_pic, states(state_name)')
            .neq('id', cityId)
            .limit(6);
        cities = List<Map<String, dynamic>>.from(citiesRaw);
        debugPrint("Found ${cities.length} other cities");
      } catch (e) {
        debugPrint("Cities fetch error: $e");
      }

      // ── 4. Related public trips ────────────────────────
      // ── 4. Related public trips (ALL public trips for this state) ──
      List<Map<String, dynamic>> trips = [];
      if (stateId != null) {
        try {
          final tripsRaw = await Supabase.instance.client
              .from('trip')
              .select(
              'id, title, trip_date, days, pax, likes, state, is_public, '
                  'user(id, username), '
                  'states(state_name, state_pic)')
              .eq('is_public', true)
              .eq('state', stateId)
              .order('likes', ascending: false);
          // No .limit() → returns ALL public trips for this state
          trips = List<Map<String, dynamic>>.from(tripsRaw);
          debugPrint("Found ${trips.length} related trips");
        } catch (e) {
          debugPrint("Trips fetch error: $e");
        }
      }

      setState(() {
        _popularLocations = locs;
        _otherCities = cities;
        _relatedTrips = trips;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('CityDetail fetch error: $e');
      setState(() => _isLoading = false);
    }
  }

  void _openLocation(Map<String, dynamic> loc) {
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => LocationDetailScreen(location: loc)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cityName = widget.city['city_name'] ?? 'Unknown City';
    final stateName =
        widget.city['states']?['state_name']?.toString() ?? 'No State';
    final description = widget.city['desc'] ?? 'No description available.';
    final imageUrl = widget.city['city_pic']?.toString() ?? '';

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: Colors.white,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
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
            actions: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: CircleAvatar(
                  backgroundColor: Colors.white,
                  child: IconButton(
                    icon: const Icon(Icons.share_outlined,
                        size: 18, color: Color(0xFF1a4d8c)),
                    onPressed: () {},
                  ),
                ),
              ),
            ],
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
                  // Name and state
                  Text(cityName,
                      style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1a4d8c))),
                  const SizedBox(height: 6),
                  Text(stateName,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.blueGrey)),

                  const SizedBox(height: 14),

                  // Description
                  Text(
                    description.length > 200
                        ? '${description.substring(0, 200)}...'
                        : description,
                    style: const TextStyle(
                        fontSize: 14, color: Colors.black54, height: 1.6),
                  ),

                  const SizedBox(height: 18),

                  // Plan a Trip button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final stateId = widget.city['states']?['id'] as int?;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => NewTrip(stateId: stateId)),
                        );
                      },
                      icon: const Icon(Icons.map_outlined, size: 18),
                      label: const Text('Plan a Trip',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1a4d8c),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),

                  if (_isLoading)
                    const Center(child: CircularProgressIndicator())
                  else ...[
                    // ── Popular Places ──────────────────
                    _SubHeader(
                      title: 'Popular Places',
                      onMore: _popularLocations.isNotEmpty
                          ? () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PopularPlacesScreen(
                            title: 'Popular Places',
                            items: _popularLocations
                                .map((loc) => PlaceItem(
                              id: loc['id'],
                              name: loc['location_name'] ?? '',
                              subtitle: _firstTag(loc),
                              imageUrl: loc['location_pic']
                                  ?.toString() ??
                                  '',
                              rawData: loc,
                            ))
                                .toList(),
                            onTap: (item) {
                              if (item.rawData != null) {
                                _openLocation(item.rawData!);
                              }
                            },
                          ),
                        ),
                      )
                          : null,
                    ),
                    const SizedBox(height: 12),

                    if (_popularLocations.isEmpty)
                      Text('No locations yet.',
                          style: TextStyle(color: Colors.grey[400]))
                    else
                      SizedBox(
                        height: 145,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _popularLocations.length,
                          itemBuilder: (context, i) {
                            final loc = _popularLocations[i];
                            final locPic =
                                loc['location_pic']?.toString() ?? '';
                            final locName = loc['location_name'] ?? '';
                            final tagLabel = _firstTag(loc);

                            return GestureDetector(
                              onTap: () => _openLocation(loc),
                              child: Container(
                                width: 130,
                                margin: const EdgeInsets.only(right: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border:
                                  Border.all(color: Colors.grey.shade200),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.06),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: const BorderRadius.vertical(
                                          top: Radius.circular(14)),
                                      child: locPic.isNotEmpty
                                          ? Image.network(locPic,
                                          width: 130,
                                          height: 80,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              _placeholder(130, 80))
                                          : _placeholder(130, 80),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                          8, 6, 8, 6),
                                      child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          Text(locName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.black87)),
                                          if (tagLabel.isNotEmpty)
                                            Text(tagLabel,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                    fontSize: 11,
                                                    color: Colors.grey[500])),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                    const SizedBox(height: 28),

                    _SubHeader(title: 'Discover The Cities'),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 150,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _otherCities.length,
                        itemBuilder: (context, i) {
                          final c = _otherCities[i];
                          final cPic = c['city_pic']?.toString() ?? '';
                          final cName = c['city_name'] ?? '';
                          final cState =
                              c['states']?['state_name']?.toString() ?? '';
                          return GestureDetector(
                            onTap: () => Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => CityDetailScreen(city: c)),
                            ),
                            child: Container(
                              width: 130,
                              margin: const EdgeInsets.only(right: 12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border:
                                Border.all(color: Colors.grey.shade200),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.06),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ClipRRect(
                                    borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(14)),
                                    child: cPic.isNotEmpty
                                        ? Image.network(cPic,
                                        width: 130,
                                        height: 90,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            _placeholder(130, 90))
                                        : _placeholder(130, 90),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        8, 6, 8, 6),
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(cName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.black87)),
                                        if (cState.isNotEmpty)
                                          Text(cState,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey[500])),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 28),

                    // ── Related Trips ───────────────────
                    _SubHeader(title: 'Related Trips'),
                    const SizedBox(height: 12),
                    if (_relatedTrips.isEmpty)
                      Container(
                        height: 80,
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: const Center(
                          child: Text('No public trips for this state yet.',
                              style: TextStyle(color: Colors.grey)),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _relatedTrips.length,
                        itemBuilder: (context, i) {
                          return _RelatedTripTile(
                            trip: _relatedTrips[i],
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PublicTripDetailScreen(
                                    trip: _relatedTrips[i]),
                              ),
                            ),
                          );
                        },
                      ),
                  ],

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _firstTag(Map<String, dynamic> loc) {
    final tags = loc['location_tags'] as List? ?? [];
    if (tags.isEmpty) return '';
    return tags.first['interests']?['name']?.toString() ?? '';
  }
}

// ─── Related Trip Tile ──────────────────────────────────────────────────────
class _RelatedTripTile extends StatelessWidget {
  final Map<String, dynamic> trip;
  final VoidCallback onTap;
  const _RelatedTripTile({required this.trip, required this.onTap});

  /// Use the first trip_gallery image as thumbnail
  String _thumbnail() {
    // Use state pic since trip_gallery has no direct FK to trip
    final statePic = trip['states']?['state_pic']?.toString() ?? '';
    if (statePic.isNotEmpty) return statePic;
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final title = trip['title']?.toString() ?? 'Untitled';
    final username = trip['user']?['username']?.toString() ?? '';
    final stateName = trip['states']?['state_name']?.toString() ?? '';
    final days = trip['days']?.toString() ?? '?';
    final pax = trip['pax'] ?? 0;
    final likes = trip['likes'] ?? 0;
    final thumb = _thumbnail();

    // e.g. pax = 2 → show "1-2", pax = 1 → show "1"
    final paxLabel = pax <= 1 ? '$pax' : '1-$pax';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            // ── Thumbnail ──────────────────────────────────
            ClipRRect(
              borderRadius:
              const BorderRadius.horizontal(left: Radius.circular(16)),
              child: thumb.isNotEmpty
                  ? Image.network(
                thumb,
                width: 90,
                height: 100,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _thumbPlaceholder(),
              )
                  : _thumbPlaceholder(),
            ),

            // ── Content ────────────────────────────────────
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title + arrow
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.black87),
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios,
                            size: 13, color: Colors.grey),
                      ],
                    ),

                    // Username
                    if (username.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text('@$username',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey[500])),
                    ],

                    const SizedBox(height: 6),

                    // State chip (e.g. Georgetown, Penang)
                    if (stateName.isNotEmpty)
                      _Chip(
                        icon: Icons.location_on,
                        label: stateName,
                        iconColor: Colors.redAccent,
                      ),

                    const SizedBox(height: 6),

                    // Stats: days | pax | likes
                    Row(
                      children: [
                        _Chip(
                          icon: Icons.calendar_today_outlined,
                          label: '$days Days',
                          iconColor: Colors.grey,
                        ),
                        const SizedBox(width: 10),
                        _Chip(
                          icon: Icons.people_outline,
                          label: paxLabel,
                          iconColor: const Color(0xFF1a4d8c),
                          textColor: const Color(0xFF1a4d8c),
                        ),
                        const Spacer(),
                        // const Icon(Icons.favorite,
                        //     size: 13, color: Colors.redAccent),
                        // const SizedBox(width: 3),
                        // Text('$likes',
                        //     style: const TextStyle(
                        //         fontSize: 12,
                        //         color: Colors.redAccent,
                        //         fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _thumbPlaceholder() => Container(
    width: 90,
    height: 100,
    color: const Color(0xFFE8F0FA),
    child: const Icon(Icons.map_outlined,
        color: Color(0xFF1a4d8c), size: 28),
  );
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color iconColor;
  final Color? textColor;
  const _Chip(
      {required this.icon,
        required this.label,
        required this.iconColor,
        this.textColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: iconColor),
        const SizedBox(width: 3),
        Text(label,
            style: TextStyle(
                fontSize: 12,
                color: textColor ?? Colors.grey[600],
                fontWeight: FontWeight.w500)),
      ],
    );
  }
}

Widget _placeholder(double w, double h) => Container(
    width: w,
    height: h,
    color: Colors.grey[200],
    child: const Icon(Icons.image_not_supported, color: Colors.grey));

class _SubHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onMore;
  const _SubHeader({required this.title, this.onMore});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title,
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold)),
        if (onMore != null)
          GestureDetector(
            onTap: onMore,
            child: Row(children: const [
              Text('More',
                  style:
                  TextStyle(fontSize: 13, color: Color(0xFF1a4d8c))),
              SizedBox(width: 2),
              Icon(Icons.arrow_forward,
                  size: 13, color: Color(0xFF1a4d8c)),
            ]),
          ),
      ],
    );
  }
}