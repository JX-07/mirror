import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:kakitravel/features/user/discover/popular_place.dart';
import 'package:kakitravel/features/user/discover/location_detail.dart';

class CityDetailScreen extends StatefulWidget {
  final Map<String, dynamic> city;
  const CityDetailScreen({super.key, required this.city});

  @override
  State<CityDetailScreen> createState() => _CityDetailScreenState();
}

class _CityDetailScreenState extends State<CityDetailScreen> {
  List<Map<String, dynamic>> _popularLocations = [];
  List<Map<String, dynamic>> _otherCities = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchRelatedData();
  }

  Future<void> _fetchRelatedData() async {
    try {
      final cityId = widget.city['id'];

      final locs = await Supabase.instance.client
          .from('locations')
          .select(
          'id, location_name, description, location_pic, cities(id, city_name), location_tags(interests(id, name, image))')
          .eq('City', cityId);

      final cities = await Supabase.instance.client
          .from('cities')
          .select('id, city_name, city_pic, states(state_name)')
          .neq('id', cityId)
          .limit(6);

      setState(() {
        _popularLocations = List<Map<String, dynamic>>.from(locs);
        _otherCities = List<Map<String, dynamic>>.from(cities);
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
          // ── Pinned hero ────────────────────────────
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

          // ── Body ──────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name + state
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
                      onPressed: () {},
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

                    // ── Discover The Cities ─────────────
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
                    Container(
                      height: 80,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: const Center(
                        child: Text('No trips yet.',
                            style: TextStyle(color: Colors.grey)),
                      ),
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

// ── Helpers ───────────────────────────────────────────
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