import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kakitravel/features/user/discover/location_detail.dart';
import 'dart:async';

class TripMap extends StatefulWidget {
  final int tripId;

  const TripMap({super.key, required this.tripId});

  @override
  State<TripMap> createState() => _TripMapState();
}

class _TripMapState extends State<TripMap> {
  final SupabaseClient _supabase = Supabase.instance.client;
  final MapController _mapController = MapController();

  List<dynamic> _locations = [];
  List<dynamic> _memberLocations = [];

  bool _isLoading = true;
  Map<String, dynamic>? _selectedLocation;
  Map<String, dynamic>? _selectedMember;

  Position? _myPosition;
  int? _currentUserId;

  Timer? _locationTimer;
  late RealtimeChannel _locationChannel;

  @override
  void initState() {
    super.initState();
    _initAndLoad();
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    _supabase.removeChannel(_locationChannel);
    super.dispose();
  }

  Future<void> _initAndLoad() async {
    await _fetchCurrentUserId();
    _fetchLocations();
    _fetchMemberLocations();
    _setupRealtimeSubscription();
    _logUserLocation();

    _locationTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      _logUserLocation();
    });
  }

  Future<void> _fetchCurrentUserId() async {
    try {
      final authUser = _supabase.auth.currentUser;
      if (authUser == null) return;

      final response = await _supabase
          .from('user')
          .select('id, name, username')
          .eq('email', authUser.email!)
          .single();

      setState(() => _currentUserId = response['id'] as int);
      debugPrint("Found user id: $_currentUserId");
    } catch (e) {
      debugPrint("Error fetching current user id: $e");
    }
  }

  void _setupRealtimeSubscription() {
    _locationChannel = _supabase
        .channel('public:trip_member_logs')
        .onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'trip_member_logs',
      callback: (payload) {
        debugPrint("Realtime change received: $payload");
        _fetchMemberLocations();
      },
    )
        .subscribe();
  }

  // Fetch trip places — include address, open_time, closed_time for LocationDetailScreen
  Future<void> _fetchLocations() async {
    try {
      debugPrint("=== Fetching trip locations ===");
      final response = await _supabase
          .from('trip_place')
          .select(
          '*, locations(id, location_name, description, location_pic, price_range, address, open_time, closed_time, coordinates, cities(id, city_name), location_tags(interests(id, name, image))), trip_day!inner(trip)')
          .eq('trip_day.trip', widget.tripId);

      debugPrint("=== Fetched ${response.length} trip places ===");
      setState(() {
        _locations = response;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching trip places: $e");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchMemberLocations() async {
    try {
      final response = await _supabase
          .from('latest_member_locations')
          .select('user_id, latitude, longitude, created_at')
          .eq('trip_id', widget.tripId);

      debugPrint("Raw member locations: $response");

      // Enrich each member location with user info
      List<Map<String, dynamic>> enriched = [];
      for (final loc in response) {
        // Skip current user
        if (loc['user_id'] == _currentUserId) continue;

        try {
          final userInfo = await _supabase
              .from('user')
              .select('id, name, username')
              .eq('id', loc['user_id'])
              .single();

          enriched.add({
            ...loc,
            'name': userInfo['name'] ?? userInfo['username'] ?? 'Friend',
            'username': userInfo['username'] ?? '',
          });
          debugPrint("Added member: ${userInfo['username']} at ${loc['latitude']}, ${loc['longitude']}");
        } catch (e) {
          debugPrint("Could not fetch user ${loc['user_id']}: $e");
          enriched.add({
            ...loc,
            'name': 'Friend',
            'username': '',
          });
        }
      }

      setState(() => _memberLocations = enriched);
      debugPrint("Total members on map: ${_memberLocations.length}");
    } catch (e) {
      debugPrint("Error fetching member locations: $e");
    }
  }

  Future<void> _logUserLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text("Location permission permanently denied."),
              action: SnackBarAction(
                label: "Open Settings",
                onPressed: () => Geolocator.openAppSettings(),
              ),
            ),
          );
        }
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      if (mounted) setState(() => _myPosition = position);

      if (_currentUserId == null) {
        await _fetchCurrentUserId();
        if (_currentUserId == null) return;
      }

      await _supabase.from('trip_member_logs').insert({
        'trip_id': widget.tripId,
        'user_id': _currentUserId,
        'latitude': position.latitude,
        'longitude': position.longitude,
      });
      debugPrint("Location logged successfully.");
    } catch (e, stack) {
      debugPrint("ERROR in _logUserLocation: $e");
      debugPrint("$stack");
    }
  }

  String _getDistance(double friendLat, double friendLng) {
    if (_myPosition == null) return "";
    final meters = Geolocator.distanceBetween(
      _myPosition!.latitude,
      _myPosition!.longitude,
      friendLat,
      friendLng,
    );
    if (meters < 1000) return "${meters.toStringAsFixed(0)} m";
    return "${(meters / 1000).toStringAsFixed(1)} km";
  }

  String _getLastUpdated(dynamic createdAt) {
    if (createdAt == null) return "Unknown";
    try {
      final time = DateTime.parse(createdAt.toString()).toLocal();
      final diff = DateTime.now().difference(time);
      if (diff.inMinutes < 1) return "Just now";
      if (diff.inMinutes < 60) return "${diff.inMinutes} minutes ago";
      if (diff.inHours < 24) return "${diff.inHours} hours ago";
      return "${diff.inDays} days ago";
    } catch (e) {
      return "Unknown";
    }
  }

  String _formatPrice(dynamic price) {
    if (price == null ||
        price.toString() == '0' ||
        price.toString().isEmpty) return "Free";
    return "RM ${price.toString()}";
  }

  String _formatTime(dynamic timeString) {
    if (timeString == null || timeString.toString().isEmpty) return 'N/A';
    try {
      final parts = timeString.toString().split(':');
      int hour = int.parse(parts[0]);
      final minute = parts[1];
      String period = hour >= 12 ? 'pm' : 'am';
      if (hour > 12) hour -= 12;
      if (hour == 0) hour = 12;
      return "$hour${minute == '00' ? '' : ':$minute'}$period";
    } catch (e) {
      return timeString.toString();
    }
  }

  void _handleZoom(double delta) {
    final newZoom = _mapController.camera.zoom + delta;
    _mapController.move(_mapController.camera.center, newZoom);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
        children: [
          // 1. Map
          GestureDetector(
            onTap: () {
              setState(() {
                _selectedLocation = null;
                _selectedMember = null;
              });
            },
            child: FlutterMap(
              mapController: _mapController,
              options: const MapOptions(
                initialCenter: LatLng(3.1390, 101.6869),
                initialZoom: 10.0,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                ),
                MarkerLayer(
                  markers: [
                    // Trip Place Markers
                    ..._locations.map((item) {
                      final locationData = item['locations'];
                      if (locationData == null) return null;
                      final coords = locationData['coordinates']
                      as List<dynamic>;

                      return Marker(
                        point: LatLng(
                          double.parse(coords[0].toString()),
                          double.parse(coords[1].toString()),
                        ),
                        width: 40,
                        height: 40,
                        child: GestureDetector(
                          onTap: () => setState(() {
                            // Store full locationData for navigation
                            _selectedLocation = Map<String, dynamic>.from(locationData);
                            _selectedMember = null;
                          }),
                          child: const Icon(
                            Icons.location_pin,
                            color: Color(0xff1a4d8c),
                            size: 40,
                          ),
                        ),
                      );
                    }).whereType<Marker>(),

                    // My Location Marker
                    if (_myPosition != null)
                      Marker(
                        point: LatLng(
                          _myPosition!.latitude,
                          _myPosition!.longitude,
                        ),
                        width: 60,
                        height: 60,
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.bottomCenter,
                          children: [
                            const Icon(
                              Icons.person_pin_circle,
                              color: Colors.blue,
                              size: 35,
                            ),
                            Positioned(
                              top: -18,
                              child: Container(
                                padding:
                                const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.blue,
                                  borderRadius:
                                  BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  "You",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Friend Markers
                    ..._memberLocations.map((log) {
                      final name =
                          log['name'] ?? log['username'] ?? 'Friend';
                      final firstName = name.split(' ').first;
                      final avatarUrl = log['avatar_url'];

                      return Marker(
                        point: LatLng(
                          log['latitude'],
                          log['longitude'],
                        ),
                        width: 60,
                        height: 60,
                        child: GestureDetector(
                          onTap: () => setState(() {
                            _selectedMember = log;
                            _selectedLocation = null;
                          }),
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.bottomCenter,
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: Colors.green,
                                backgroundImage: avatarUrl != null
                                    ? NetworkImage(avatarUrl)
                                    : null,
                                child: avatarUrl == null
                                    ? Text(
                                  firstName[0].toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight:
                                    FontWeight.bold,
                                  ),
                                )
                                    : null,
                              ),
                              Positioned(
                                top: -18,
                                child: Container(
                                  padding:
                                  const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.green,
                                    borderRadius:
                                    BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    firstName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ].toList(),
                ),
              ],
            ),
          ),

          // 2. Back Button
          // Temporary test button — remove after testing
          Positioned(
            top: 40,
            right: 60,
            child: CircleAvatar(
              backgroundColor: Colors.orange,
              child: IconButton(
                icon: const Icon(Icons.add_location, color: Colors.white),
                onPressed: () async {
                  // Insert a fake member location for testing
                  await _supabase.from('trip_member_logs').insert({
                    'trip_id': widget.tripId,
                    'user_id': 2, // use a different user id than current
                    'latitude': 5.4164,
                    'longitude': 100.3327,
                  });
                  _fetchMemberLocations();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Test location inserted!")),
                  );
                },
              ),
            ),
          ),

          // 3. Zoom Buttons
          Positioned(
            right: 15,
            bottom: 50,
            child: Column(
              children: [
                FloatingActionButton(
                  mini: true,
                  heroTag: "zoomIn",
                  onPressed: () => _handleZoom(1),
                  child: const Icon(Icons.add),
                ),
                const SizedBox(height: 10),
                FloatingActionButton(
                  mini: true,
                  heroTag: "zoomOut",
                  onPressed: () => _handleZoom(-1),
                  child: const Icon(Icons.remove),
                ),
              ],
            ),
          ),

          // 4. Friend Info Card
          if (_selectedMember != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildFriendCard(_selectedMember!),
            ),

          // 5. Place Info Card
          if (_selectedLocation != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildPlaceCard(_selectedLocation!),
            ),
        ],
      ),
    );
  }

  // ── Place Card — View Details navigates to LocationDetailScreen ──
  Widget _buildPlaceCard(Map<String, dynamic> location) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            location['location_name'] ?? "Unknown",
            style: const TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          // Address
          if ((location['address'] ?? '').toString().isNotEmpty)
            Row(
              children: [
                const Icon(Icons.location_on,
                    size: 16, color: Colors.redAccent),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    location['address'],
                    style: const TextStyle(
                        fontSize: 13, color: Colors.black54),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 6),
          // Hours
          Row(
            children: [
              const Icon(Icons.schedule, size: 16, color: Colors.blueGrey),
              const SizedBox(width: 5),
              Text(
                "Open: ${_formatTime(location['open_time'])} – ${_formatTime(location['closed_time'])}",
                style: const TextStyle(fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Price
          Row(
            children: [
              const Icon(Icons.attach_money,
                  size: 16, color: Colors.blueGrey),
              const SizedBox(width: 5),
              Text(
                "Price: ${_formatPrice(location['price_range'])}",
                style: const TextStyle(fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // View Details button → LocationDetailScreen
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        LocationDetailScreen(location: location),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff1a4d8c),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text("View Details"),
            ),
          ),
        ],
      ),
    );
  }

  // ── Friend Card ──────────────────────────────────────────────────
  Widget _buildFriendCard(Map<String, dynamic> member) {
    final name = member['name'] ?? member['username'] ?? 'Friend';
    final username = member['username'] ?? '';
    final lat = member['latitude'] as double;
    final lng = member['longitude'] as double;
    final distance = _getDistance(lat, lng);
    final lastUpdated = _getLastUpdated(member['created_at']);
    final firstName = name.split(' ').first;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.green,
                child: Text(
                  firstName[0].toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "$name's Location",
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (username.isNotEmpty)
                      Text("@$username",
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 13)),
                    if (distance.isNotEmpty)
                      Text(distance,
                          style: const TextStyle(
                              color: Colors.blue, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.access_time,
                    size: 18, color: Colors.grey),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Last Updated",
                        style: TextStyle(
                            fontSize: 11, color: Colors.grey)),
                    Text(lastUpdated,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}