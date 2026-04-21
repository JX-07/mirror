import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kakitravel/features/user/discover/location_detail.dart';
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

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

  final Map<String, String> _addressCache = {};
  bool _isReverseGeocoding = false;
  String? _currentAddress;

  // ── Lifecycle ────────────────────────────────────────────────────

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

  // ── Init ─────────────────────────────────────────────────────────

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

  // ── Data Fetching ─────────────────────────────────────────────────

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

  Future<void> _fetchLocations() async {
    try {
      debugPrint("=== Fetching trip locations ===");
      final response = await _supabase
          .from('trip_place')
          .select(
          '*, locations(id, location_name, description, location_pic, price_range, address, open_time, closed_time, coordinates, cities(id, city_name), location_tags(interests(id, name, image))), trip_day!inner(trip, date)')
          .eq('trip_day.trip', widget.tripId);

      response.sort((a, b) {
        final dateA = DateTime.parse(a['trip_day']['date']);
        final dateB = DateTime.parse(b['trip_day']['date']);
        if (dateA != dateB) return dateA.compareTo(dateB);
        return (a['order'] as int).compareTo(b['order'] as int);
      });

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

      List<Map<String, dynamic>> enriched = [];
      for (final loc in response) {
        if (loc['user_id'] == _currentUserId) continue;

        try {
          final userInfo = await _supabase
              .from('user')
              .select('id, name, username, profile_pic, phone_no')
              .eq('id', loc['user_id'])
              .single();

          enriched.add({
            ...loc,
            'name': userInfo['name']?.toString().trim().isNotEmpty == true
                ? userInfo['name']
                : userInfo['username']?.toString().trim().isNotEmpty == true
                ? userInfo['username']
                : 'Friend',
            'username': userInfo['username'] ?? '',
            'profile_pic': userInfo['profile_pic'],
            'phone_no': userInfo['phone_no'],
          });
        } catch (e) {
          debugPrint("Could not fetch user ${loc['user_id']}: $e");
          enriched.add({...loc, 'name': 'Friend', 'username': ''});
        }
      }

      setState(() => _memberLocations = enriched);
      debugPrint("Total members on map: ${_memberLocations.length}");
    } catch (e) {
      debugPrint("Error fetching member locations: $e");
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────

  Future<void> _getAddress(double lat, double lng) async {
    final key = "${lat.toStringAsFixed(5)}_${lng.toStringAsFixed(5)}";
    if (_addressCache.containsKey(key)) {
      setState(() => _currentAddress = _addressCache[key]);
      return;
    }

    setState(() {
      _isReverseGeocoding = true;
      _currentAddress = "Fetching address...";
    });

    try {
      final url = Uri.parse(
          "https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lng&zoom=18&addressdetails=1");
      final response =
      await http.get(url, headers: {'User-Agent': 'KakiTravel_App'});

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final address = data['display_name'] ?? "Unknown Address";
        _addressCache[key] = address;
        setState(() => _currentAddress = address);
      } else {
        setState(() => _currentAddress = "Address not found");
      }
    } catch (e) {
      debugPrint("Reverse geocoding error: $e");
      setState(() => _currentAddress = "Error fetching address");
    } finally {
      setState(() => _isReverseGeocoding = false);
    }
  }

  Future<void> _makeCall(String? phoneNumber) async {
    if (phoneNumber == null || phoneNumber.isEmpty) return;
    final Uri url = Uri.parse('tel:$phoneNumber');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      debugPrint("Could not launch $url");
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
          // Map
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: const LatLng(5.4164, 100.3327),
              initialZoom: 12.0,
              onTap: (tapPosition, point) {
                setState(() {
                  _selectedLocation = null;
                  _selectedMember = null;
                });
              },
            ),
            children: [
              TileLayer(
                urlTemplate:
                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'my.edu.tarumt.kakitravel',
              ),
              MarkerLayer(
                markers: [
                  // Trip Place Markers
                  ..._locations.asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;
                    final locationData = item['locations'];
                    if (locationData == null) return null;
                    final coords =
                    locationData['coordinates'] as List<dynamic>;

                    final lat = double.parse(coords[0].toString());
                    final lng = double.parse(coords[1].toString());
                    final isSelected = _selectedLocation != null &&
                        _selectedLocation!['id'] == locationData['id'];

                    return Marker(
                      point: LatLng(lat, lng),
                      width: isSelected ? 180 : 150,
                      height: isSelected ? 80 : 60,
                      alignment: Alignment.topCenter,
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedLocation =
                            Map<String, dynamic>.from(locationData);
                            _selectedMember = null;
                          });
                          _getAddress(lat, lng);
                        },
                        child: _buildLocationMarker(
                          index + 1,
                          locationData['location_name'] ?? "",
                          isSelected,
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
                      width: 80,
                      height: 80,
                      child: _buildMemberMarker("You", null, false),
                    ),

                  // Friend Markers
                  ..._memberLocations.map((log) {
                    final name =
                    log['name']?.toString().trim().isNotEmpty == true
                        ? log['name']
                        : log['username']?.toString().trim().isNotEmpty == true
                        ? log['username']
                        : 'Friend';
                    final isSelected = _selectedMember != null &&
                        _selectedMember!['user_id'] == log['user_id'];

                    return Marker(
                      point: LatLng(
                        log['latitude'],
                        log['longitude'],
                      ),
                      width: isSelected ? 100 : 80,
                      height: isSelected ? 100 : 80,
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedMember = log;
                            _selectedLocation = null;
                          });
                          _getAddress(log['latitude'], log['longitude']);
                        },
                        child: _buildMemberMarker(
                          name,
                          log['profile_pic'],
                          isSelected,
                        ),
                      ),
                    );
                  }),
                ].toList(),
              ),
            ],
          ),

          // Back button
          Positioned(
            top: 30,
            left: 20,
            child: IconButton(
              onPressed: () {
                context.pop();
              },
              icon: Icon(Icons.chevron_left_rounded)
            ),
          ),

          // Zoom Buttons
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

          // Friend Info Card
          if (_selectedMember != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildFriendCard(_selectedMember!),
            ),

          // Place Info Card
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

  Widget _buildLocationMarker(int number, String name, bool isSelected) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: isSelected ? 36 : 30,
                  height: isSelected ? 48 : 40,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(isSelected ? 18 : 15),
                      topRight: Radius.circular(isSelected ? 18 : 15),
                      bottomLeft: Radius.circular(isSelected ? 18 : 15),
                      bottomRight: const Radius.circular(4),
                    ),
                    boxShadow: const [
                      BoxShadow(color: Colors.black26, blurRadius: 4)
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    "$number",
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onPrimary,
                      fontSize: isSelected ? 16 : 13,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [
                        BoxShadow(color: Colors.black12, blurRadius: 2)
                      ],
                    ),
                    child: Text(
                      name,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold)
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMemberMarker(
      String name, String? profilePic, bool isSelected) {
    final firstName =
    name.isNotEmpty ? name.split(' ').first : '?';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Theme.of(context).colorScheme.secondary, width: 2),
                boxShadow: const [
                  BoxShadow(color: Colors.black26, blurRadius: 4)
                ],
              ),
              child: CircleAvatar(
                radius: isSelected ? 24 : 20,
                backgroundColor: Colors.green.shade100,
                backgroundImage:
                (profilePic != null && profilePic.isNotEmpty)
                    ? NetworkImage(profilePic)
                    : const AssetImage('assets/images/default_profile.png') as ImageProvider,
              ),
            ),
            if (firstName.toLowerCase() == "you")
              Positioned(
                bottom: -2,
                right: -2,
                child: Icon(Icons.stars, color: Theme.of(context).colorScheme.primary, size: 18),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.secondary,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            firstName,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onPrimary)
          ),
        ),
      ],
    );
  }

  Widget _buildPlaceCard(Map<String, dynamic> location) {
    final coords = location['coordinates'] as List<dynamic>;
    final lat = double.parse(coords[1].toString());
    final lng = double.parse(coords[0].toString());
    final distance = _getDistance(lat, lng);

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 30),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 15, spreadRadius: 5)
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(bottom: 20),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  location['location_name'] ?? "Unknown",
                  style: Theme.of(context).textTheme.titleMedium
                )
              ),
              if (distance.isNotEmpty)
                Text(
                  distance,
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.location_on_rounded,
                size: 18,
                color: Theme.of(context).colorScheme.primary
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _currentAddress ?? "Locating...",
                  style: Theme.of(context).textTheme.bodyMedium,
                )
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.access_time_filled_rounded,
                size: 18,
                color: Theme.of(context).colorScheme.primary
              ),
              const SizedBox(width: 10),
              Text(
                "Open ${_formatTime(location['open_time'])} · Closes ${_formatTime(location['closed_time'])}",
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.attach_money_rounded,
                size: 18,
                color: Theme.of(context).colorScheme.primary
              ),
              const SizedBox(width: 10),
              Text(
                "${_formatPrice(location['price_range'])} per person",
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
          const SizedBox(height: 24),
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
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text("View Details"),
                  SizedBox(width: 8),
                  Icon(Icons.chevron_right, size: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Friend Card ───────────────────────────────────────────────────

  Widget _buildFriendCard(Map<String, dynamic> member) {
    final name = member['name']?.toString().trim().isNotEmpty == true
        ? member['name']
        : member['username']?.toString().trim().isNotEmpty == true
        ? member['username']
        : 'Friend';
    final lat = member['latitude'] as double;
    final lng = member['longitude'] as double;
    final distance = _getDistance(lat, lng);
    final lastUpdated = _getLastUpdated(member['created_at']);
    final phone = member['phone_no'];

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 15, spreadRadius: 5)
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(bottom: 20),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  "$name's Location",
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xff1a4d8c)),
                ),
              ),
              if (distance.isNotEmpty)
                Text(
                  distance,
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_on,
                  size: 18, color: Color(0xff1a4d8c)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _currentAddress ?? "Locating...",
                  style: TextStyle(
                      fontSize: 14,
                      color: Colors.blueGrey.shade700,
                      height: 1.4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              // Last Updated Card
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(20),
                    border:
                    Border.all(color: Colors.blue.shade100, width: 1),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.history,
                          color: Colors.blue.shade700, size: 28),
                      const SizedBox(height: 8),
                      const Text("Last Updated",
                          style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(lastUpdated,
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade900)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Call Now Card
              Expanded(
                child: Opacity(
                  opacity:
                  (phone != null && phone.toString().isNotEmpty) ? 1.0 : 0.5,
                  child: GestureDetector(
                    onTap: () => _makeCall(phone?.toString()),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: Colors.green.shade100, width: 1),
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.call,
                              color: Colors.green.shade700, size: 28),
                          const SizedBox(height: 8),
                          const Text("Call Now",
                              style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(
                            phone?.toString() ?? "NOT AVAILABLE",
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade900,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}