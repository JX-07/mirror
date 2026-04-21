import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:geolocator/geolocator.dart';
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
  int? _currentUserId; // int8 user id from your 'user' table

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

  // --- Init: get user id first, then load everything ---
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

  // --- Get current user's int8 id from your 'user' table ---
  Future<void> _fetchCurrentUserId() async {
    try {
      final authUser = _supabase.auth.currentUser;
      if (authUser == null) {
        debugPrint("No auth user found.");
        return;
      }

      debugPrint("Auth email: ${authUser.email}");

      // Match by email to get the int8 user id
      final response = await _supabase
          .from('user')
          .select('id, name, username')
          .eq('email', authUser.email!)
          .single();

      setState(() {
        _currentUserId = response['id'] as int;
      });
      debugPrint("Found user id: $_currentUserId (${response['username']})");
    } catch (e) {
      debugPrint("Error fetching current user id: $e");
    }
  }

  // --- Realtime ---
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

  // --- Fetch trip place markers ---
  Future<void> _fetchLocations() async {
    try {
      debugPrint("=== Fetching trip locations ===");
      final response = await _supabase
          .from('trip_place')
          .select('*, locations(*), trip_day!inner(trip)')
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

  // --- Fetch member locations with user info joined ---
  Future<void> _fetchMemberLocations() async {
    try {
      debugPrint("=== Fetching member locations ===");

      // Join trip_member_logs with user table to get name, username
      final response = await _supabase
          .from('latest_member_locations')
          .select('user_id, latitude, longitude, created_at')
          .eq('trip_id', widget.tripId);

      debugPrint("Raw member locations: $response");

      // For each member, fetch their user info
      List<Map<String, dynamic>> enriched = [];
      for (final loc in response) {
        if (loc['user_id'] == _currentUserId) continue; // skip myself

        try {
          final userInfo = await _supabase
              .from('user')
              .select('id, name, username, email')
              .eq('id', loc['user_id'])
              .single();

          enriched.add({
            ...loc,
            'name': userInfo['name'] ?? userInfo['username'] ?? 'Friend',
            'username': userInfo['username'] ?? '',
            'email': userInfo['email'] ?? '',
          });
        } catch (e) {
          debugPrint("Could not fetch user info for ${loc['user_id']}: $e");
          enriched.add({
            ...loc,
            'name': 'Friend',
            'username': '',
            'email': '',
          });
        }
      }

      setState(() {
        _memberLocations = enriched;
      });
      debugPrint("=== Fetched ${_memberLocations.length} member locations ===");
    } catch (e) {
      debugPrint("Error fetching member locations: $e");
    }
  }

  // --- Log current user location ---
  Future<void> _logUserLocation() async {
    try {
      // STEP 1: Check location service
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint("Location services disabled.");
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text("Please enable location services.")),
          );
        }
        return;
      }

      // STEP 2: Check permission
      LocationPermission permission = await Geolocator.checkPermission();
      debugPrint("Permission status: $permission");

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          debugPrint("Permission denied.");
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        debugPrint("Permission permanently denied.");
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
              const Text("Location permission permanently denied."),
              action: SnackBarAction(
                label: "Open Settings",
                onPressed: () => Geolocator.openAppSettings(),
              ),
            ),
          );
        }
        return;
      }

      // STEP 3: Get position
      debugPrint("Getting current position...");
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      debugPrint(
          "Position: ${position.latitude}, ${position.longitude}");

      if (mounted) {
        setState(() => _myPosition = position);
      }

      // STEP 4: Check user id
      if (_currentUserId == null) {
        debugPrint("No user id found — retrying fetch...");
        await _fetchCurrentUserId();
        if (_currentUserId == null) {
          debugPrint("Still no user id — aborting.");
          return;
        }
      }

      // STEP 5: Insert to Supabase
      debugPrint("=== Inserting location ===");
      debugPrint(
          "trip_id: ${widget.tripId}, user_id: $_currentUserId");
      debugPrint(
          "lat: ${position.latitude}, lng: ${position.longitude}");

      await _supabase.from('trip_member_logs').insert({
        'trip_id': widget.tripId,
        'user_id': _currentUserId,
        'latitude': position.latitude,
        'longitude': position.longitude,
      });

      debugPrint("=== Location logged successfully! ===");
    } catch (e, stack) {
      debugPrint("ERROR in _logUserLocation: $e");
      debugPrint("STACK: $stack");
    }
  }

  // --- Helpers ---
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
        price.toString().isEmpty) {
      return "Free";
    }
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

  // --- Build ---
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
                    // Trip Place Markers (Blue Pins)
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
                            _selectedLocation = locationData;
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
                                    horizontal: 6, vertical: 2),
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
                                child: Text(
                                  firstName[0].toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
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
          Positioned(
            top: 40,
            left: 10,
            child: CircleAvatar(
              backgroundColor: Colors.white,
              child: IconButton(
                icon: const Icon(Icons.arrow_back,
                    color: Colors.black),
                onPressed: () => Navigator.pop(context),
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

  // --- Friend Card ---
  Widget _buildFriendCard(Map<String, dynamic> user) {
    final name = user['name'] ?? user['username'] ?? 'Friend';
    final username = user['username'] ?? '';
    final lat = user['latitude'] as double;
    final lng = user['longitude'] as double;
    final distance = _getDistance(lat, lng);
    final lastUpdated = _getLastUpdated(user['created_at']);
    final firstName = name.split(' ').first;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 10)
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header: avatar + name + distance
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
                      Text(
                        "@$username",
                        style: const TextStyle(
                            color: Colors.grey, fontSize: 13),
                      ),
                    if (distance.isNotEmpty)
                      Text(
                        distance,
                        style: const TextStyle(
                            color: Colors.blue, fontSize: 13),
                      ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Last Updated box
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
                    const Text(
                      "Last Updated",
                      style:
                      TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    Text(
                      lastUpdated,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Place Card ---
  Widget _buildPlaceCard(Map<String, dynamic> location) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 10)
        ],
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
          Row(
            children: [
              const Icon(Icons.location_on, size: 16),
              const SizedBox(width: 5),
              Expanded(
                  child: Text(location['address'] ?? "No address")),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              const Icon(Icons.schedule, size: 16),
              const SizedBox(width: 5),
              Text(
                "Open: ${_formatTime(location['open_time'])} - ${_formatTime(location['closed_time'])}",
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              const Icon(Icons.attach_money, size: 16),
              const SizedBox(width: 5),
              Text(
                  "Price: ${_formatPrice(location['price_range'])}"),
            ],
          ),
          const SizedBox(height: 15),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff1a4d8c),
                foregroundColor: Colors.white,
              ),
              child: const Text("View Details"),
            ),
          ),
        ],
      ),
    );
  }
}