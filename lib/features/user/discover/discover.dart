import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:kakitravel/features/user/discover/city_detail.dart';
import 'package:kakitravel/features/user/discover/location_detail.dart';
import 'package:kakitravel/features/user/discover/popular_place.dart';
import 'package:kakitravel/features/user/discover/public_trip_detail.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _allCities = [];
  List<Map<String, dynamic>> _allLocations = [];
  List<Map<String, dynamic>> _allTrips = [];
  List<Map<String, dynamic>> _availableInterests = [];
  bool _isLoading = true;

  String _sortBy = 'Relevance';
  List<String> _selectedInterests = [];
  double _budgetMin = 0;
  double _budgetMax = 1000;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    try {
      final cities = await Supabase.instance.client
          .from('cities')
          .select('id, city_name, desc, city_pic, states(state_name)');

      final locations = await Supabase.instance.client
          .from('locations')
          .select(
          'id, location_name, description, location_pic, price_range, address, open_time, closed_time, cities(id, city_name), location_tags(interests(id, name, image))');

      final interests = await Supabase.instance.client
          .from('interests')
          .select('id, name, image');

      final trips = await Supabase.instance.client
          .from('trip')
          .select('id, title, trip_date, days, pax, likes, state, is_public, user(id, username)')
          .eq('is_public', true);

      double maxPrice = 1000;
      for (final loc in locations) {
        final pr = _parsePrice(loc['price_range']);
        if (pr > maxPrice) maxPrice = pr;
      }

      setState(() {
        _allCities = List<Map<String, dynamic>>.from(cities);
        _allLocations = List<Map<String, dynamic>>.from(locations);
        _allTrips = List<Map<String, dynamic>>.from(trips);
        _availableInterests = List<Map<String, dynamic>>.from(interests);
        _budgetMax = maxPrice;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Fetch error: $e');
      setState(() => _isLoading = false);
    }
  }

  double _parsePrice(dynamic val) {
    if (val == null) return 0;
    return double.tryParse(val.toString()) ?? 0;
  }

  List<Map<String, dynamic>> get _filteredCities {
    final q = _searchController.text.toLowerCase();
    var list = _allCities
        .where((c) => c['city_name'].toString().toLowerCase().contains(q))
        .toList();
    if (_sortBy == 'A-Z') {
      list.sort((a, b) =>
          a['city_name'].toString().compareTo(b['city_name'].toString()));
    } else if (_sortBy == 'Z-A') {
      list.sort((a, b) =>
          b['city_name'].toString().compareTo(a['city_name'].toString()));
    }
    return list;
  }

  List<Map<String, dynamic>> get _filteredLocations {
    final q = _searchController.text.toLowerCase();
    return _allLocations.where((loc) {
      final nameMatch =
      loc['location_name'].toString().toLowerCase().contains(q);
      final interestMatch = _selectedInterests.isEmpty ||
          (loc['location_tags'] as List? ?? []).any(
                  (t) => _selectedInterests.contains(t['interests']?['name']));
      final price = _parsePrice(loc['price_range']);
      final budgetMatch =
          price == 0 || (price >= _budgetMin && price <= _budgetMax);
      return nameMatch && interestMatch && budgetMatch;
    }).toList();
  }

  List<Map<String, dynamic>> get _filteredTrips {
    final q = _searchController.text.toLowerCase();
    return _allTrips.where((trip) {
      final nameMatch =
          trip['title']?.toString().toLowerCase().contains(q) ?? false;
      return nameMatch;
    }).toList();
  }

  void _showFilterSheet() async {
    double maxPrice = 0;
    for (final loc in _allLocations) {
      final p = _parsePrice(loc['price_range']);
      if (p > maxPrice) maxPrice = p;
    }
    if (maxPrice == 0) maxPrice = 1000;

    final result = await showModalBottomSheet<_FilterResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FilterSheet(
        availableInterests: _availableInterests,
        allLocations: _allLocations,
        allCities: _allCities,
        allTrips: _allTrips,
        initialSort: _sortBy,
        initialInterests: _selectedInterests,
        initialBudgetMin: _budgetMin,
        initialBudgetMax: _budgetMax,
        maxPriceRange: maxPrice,
      ),
    );

    if (result != null) {
      setState(() {
        _sortBy = result.sortBy;
        _selectedInterests = result.selectedInterests;
        _budgetMin = result.budgetMin;
        _budgetMax = result.budgetMax;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim();
    final isSearching = query.isNotEmpty;

    final topCities = _filteredCities.take(6).toList();
    final travelerPicks = _filteredLocations.take(6).toList();
    final tripsForYou = _filteredTrips.take(6).toList();

    final bool hasActiveFilters =
        _selectedInterests.isNotEmpty || _budgetMin > 0;

    // ── Search results: merged cities + locations ──────────────
    final searchCities = isSearching ? _filteredCities : <Map<String, dynamic>>[];
    final searchLocations = isSearching ? _filteredLocations : <Map<String, dynamic>>[];

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : CustomScrollView(
          slivers: [
            // ── Search bar ─────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Search',
                          hintStyle: TextStyle(
                              color: Colors.grey[400], fontSize: 15),
                          prefixIcon: Icon(Icons.search,
                              color: Colors.grey[400], size: 20),
                          suffixIcon: isSearching
                              ? IconButton(
                            icon: const Icon(Icons.close,
                                size: 18, color: Colors.grey),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          )
                              : null,
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding:
                          const EdgeInsets.symmetric(vertical: 0),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide:
                            BorderSide(color: Colors.grey.shade200),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                                color: Color(0xFF1a4d8c), width: 1.5),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: _showFilterSheet,
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: hasActiveFilters
                              ? const Color(0xff1a4d8c)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border:
                          Border.all(color: Colors.grey.shade200),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Icon(Icons.tune_rounded,
                                color: hasActiveFilters
                                    ? Colors.white
                                    : Colors.grey[600],
                                size: 20),
                            if (hasActiveFilters)
                              Positioned(
                                top: 6,
                                right: 6,
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                      color: Colors.orange,
                                      shape: BoxShape.circle),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Search Results View ─────────────────────────────
            if (isSearching) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
                  child: Text(
                    '${searchCities.length + searchLocations.length} result${(searchCities.length + searchLocations.length) == 1 ? '' : 's'} for "$query"',
                    style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[500],
                        fontWeight: FontWeight.w500),
                  ),
                ),
              ),
              if (searchCities.isEmpty && searchLocations.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 40),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.search_off_rounded,
                              size: 48, color: Colors.grey[300]),
                          const SizedBox(height: 12),
                          Text('No results found',
                              style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey[400],
                                  fontWeight: FontWeight.w500)),
                          const SizedBox(height: 4),
                          Text('Try a different keyword',
                              style: TextStyle(
                                  fontSize: 13, color: Colors.grey[400])),
                        ],
                      ),
                    ),
                  ),
                )
              else ...[
                // Cities group
                if (searchCities.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                      child: Text('Cities',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.grey[500],
                              letterSpacing: 0.8)),
                    ),
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                          (context, index) {
                        final city = searchCities[index];
                        final name = city['city_name'] ?? '';
                        final state =
                            city['states']?['state_name']?.toString() ??
                                '';
                        final pic = city['city_pic']?.toString() ?? '';
                        return _SearchResultTile(
                          name: name,
                          subtitle: state,
                          imageUrl: pic,
                          icon: Icons.location_city_rounded,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    CityDetailScreen(city: city)),
                          ),
                        );
                      },
                      childCount: searchCities.length,
                    ),
                  ),
                ],
                // Locations group
                if (searchLocations.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                      child: Text('Locations',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.grey[500],
                              letterSpacing: 0.8)),
                    ),
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                          (context, index) {
                        final loc = searchLocations[index];
                        final name = loc['location_name'] ?? '';
                        final city =
                            loc['cities']?['city_name']?.toString() ?? '';
                        final pic =
                            loc['location_pic']?.toString() ?? '';
                        final price = double.tryParse(
                            loc['price_range']?.toString() ?? '0') ??
                            0;
                        final priceLabel =
                        price == 0 ? 'Free' : 'RM ${price.toInt()}';
                        return _SearchResultTile(
                          name: name,
                          subtitle: city,
                          imageUrl: pic,
                          badge: priceLabel,
                          icon: Icons.place_rounded,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    LocationDetailScreen(location: loc)),
                          ),
                        );
                      },
                      childCount: searchLocations.length,
                    ),
                  ),
                ],
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],

            // ── Normal Discover View (hidden while searching) ──
            if (!isSearching) ...[
              SliverToBoxAdapter(
                child: _SectionHeader(
                  title: 'Top Cities',
                  onMore: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PopularPlacesScreen(
                        title: 'Top Cities',
                        items: _allCities
                            .map((c) => PlaceItem(
                          id: c['id'],
                          name: c['city_name'] ?? '',
                          subtitle: c['states']?['state_name']
                              ?.toString() ??
                              '',
                          imageUrl:
                          c['city_pic']?.toString() ?? '',
                          rawData: c,
                        ))
                            .toList(),
                        onTap: (item) {
                          if (item.rawData != null) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => CityDetailScreen(
                                      city: item.rawData!)),
                            );
                          }
                        },
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: _HorizontalCityList(
                  cities: topCities,
                  showState: true,
                  onTap: (city) => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => CityDetailScreen(city: city)),
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: _SectionDivider()),

              SliverToBoxAdapter(
                child: _SectionHeader(
                  title: 'Traveler Picks',
                  onMore: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PopularPlacesScreen(
                        title: 'Traveler Picks',
                        items: _filteredLocations
                            .map((loc) => PlaceItem(
                          id: loc['id'],
                          name: loc['location_name'] ?? '',
                          subtitle: loc['cities']?['city_name']
                              ?.toString() ??
                              '',
                          imageUrl:
                          loc['location_pic']?.toString() ??
                              '',
                          rawData: loc,
                        ))
                            .toList(),
                        onTap: (item) {
                          if (item.rawData != null) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => LocationDetailScreen(
                                      location: item.rawData!)),
                            );
                          }
                        },
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: _HorizontalLocationList(
                  locations: travelerPicks,
                  onTap: (loc) => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            LocationDetailScreen(location: loc)),
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: _SectionDivider()),

              SliverToBoxAdapter(
                child: _SectionHeader(
                  title: 'Trips For You',
                  onMore: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PopularPlacesScreen(
                        title: 'Trips For You',
                        items: _filteredTrips
                            .map((t) => PlaceItem(
                          id: t['id'],
                          name: t['title'] ?? '',
                          subtitle: t['user']?['username']
                              ?.toString() !=
                              null
                              ? '@${t['user']['username']}'
                              : '',
                          imageUrl: '',
                          rawData: t,
                        ))
                            .toList(),
                        onTap: (item) {
                          if (item.rawData != null) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => PublicTripDetailScreen(
                                      trip: item.rawData!)),
                            );
                          }
                        },
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: _HorizontalTripList(
                  trips: tripsForYou,
                  onTap: (trip) => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            PublicTripDetailScreen(trip: trip)),
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          ],
        ),
      ),
    );
  }
}

class _FilterResult {
  final String sortBy;
  final List<String> selectedInterests;
  final double budgetMin;
  final double budgetMax;

  const _FilterResult({
    required this.sortBy,
    required this.selectedInterests,
    required this.budgetMin,
    required this.budgetMax,
  });
}

class _FilterSheet extends StatefulWidget {
  final List<Map<String, dynamic>> availableInterests;
  final List<Map<String, dynamic>> allLocations;
  final List<Map<String, dynamic>> allCities;
  final List<Map<String, dynamic>> allTrips;
  final String initialSort;
  final List<String> initialInterests;
  final double initialBudgetMin;
  final double initialBudgetMax;
  final double maxPriceRange;

  const _FilterSheet({
    required this.availableInterests,
    required this.allLocations,
    required this.allCities,
    required this.allTrips,
    required this.initialSort,
    required this.initialInterests,
    required this.initialBudgetMin,
    required this.initialBudgetMax,
    required this.maxPriceRange,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String _sort;
  late double _budgetMin;
  late double _budgetMax;
  late List<String> _interests;
  String _tab = 'All';

  @override
  void initState() {
    super.initState();
    _sort = widget.initialSort;
    _budgetMin = widget.initialBudgetMin;
    _budgetMax = widget.initialBudgetMax;
    _interests = List.from(widget.initialInterests);
  }

  double _parsePrice(dynamic val) =>
      double.tryParse(val?.toString() ?? '0') ?? 0;

  void _reset() {
    setState(() {
      _sort = 'Relevance';
      _budgetMin = 0;
      _budgetMax = widget.maxPriceRange;
      _interests = [];
      _tab = 'All';
    });
  }

  void _apply() {
    Navigator.pop(
      context,
      _FilterResult(
        sortBy: _sort,
        selectedInterests: _interests,
        budgetMin: _budgetMin,
        budgetMax: _budgetMax,
      ),
    );
  }

  List<Map<String, dynamic>> get _previewLocations {
    return widget.allLocations.where((loc) {
      final interestMatch = _interests.isEmpty ||
          (loc['location_tags'] as List? ?? [])
              .any((t) => _interests.contains(t['interests']?['name']));
      final price = _parsePrice(loc['price_range']);
      final budgetMatch =
          price == 0 || (price >= _budgetMin && price <= _budgetMax);
      return interestMatch && budgetMatch;
    }).toList();
  }

  List<Map<String, dynamic>> get _previewTrips {
    var list = List<Map<String, dynamic>>.from(widget.allTrips);

    if (_sort == 'A-Z') {
      list.sort((a, b) => (a['title'] ?? '')
          .toString()
          .compareTo((b['title'] ?? '').toString()));
    } else if (_sort == 'Z-A') {
      list.sort((a, b) => (b['title'] ?? '')
          .toString()
          .compareTo((a['title'] ?? '').toString()));
    } else if (_sort == 'Most Popular') {
      list.sort((a, b) => (b['likes'] ?? 0).compareTo(a['likes'] ?? 0));
    }

    return list;
  }

  List<Map<String, dynamic>> get _visibleInterests => widget.availableInterests;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.90,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 12),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Filter',
                    style: TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                TextButton(
                  onPressed: _reset,
                  child: const Text('Reset',
                      style: TextStyle(
                          color: Color(0xff1a4d8c),
                          fontWeight: FontWeight.w500)),
                ),
              ],
            ),
          ),

          Padding(
            padding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              children: ['All', 'Locations', 'Trips'].map((tab) {
                final isActive = _tab == tab;
                return Padding(
                  padding: const EdgeInsets.only(right: 20),
                  child: GestureDetector(
                    onTap: () => setState(() => _tab = tab),
                    child: Column(
                      children: [
                        Text(tab,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: isActive
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isActive
                                  ? const Color(0xff1a4d8c)
                                  : Colors.grey,
                            )),
                        const SizedBox(height: 4),
                        if (isActive)
                          Container(
                              height: 2,
                              width: 36,
                              color: const Color(0xff1a4d8c)),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const Divider(height: 1),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: _tab == 'Locations'
                  ? _buildLocationsTab()
                  : _tab == 'Trips'
                  ? _buildTripsTab()
                  : _buildAllTab(),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _apply,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff1a4d8c),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30)),
                  elevation: 0,
                ),
                child: const Text('Apply',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAllTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSortBy(),
        const SizedBox(height: 24),
        _buildBudgetRange(),
        const SizedBox(height: 24),
        _buildInterests(),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildLocationsTab() {
    final locs = _previewLocations;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildBudgetRange(),
        const SizedBox(height: 24),
        _buildInterests(),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Results',
                style:
                TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            Text('${locs.length} locations',
                style: TextStyle(color: Colors.grey[500], fontSize: 13)),
          ],
        ),
        const SizedBox(height: 12),
        if (locs.isEmpty)
          _emptyState('No locations match your filters.')
        else
          ...locs.take(5).map((loc) => _PreviewTile(
            name: loc['location_name'] ?? '',
            subtitle: loc['cities']?['city_name']?.toString() ?? '',
            imageUrl: loc['location_pic']?.toString() ?? '',
            badge: _priceLabel(loc['price_range']),
          )),
        if (locs.length > 5)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('+${locs.length - 5} more',
                style: const TextStyle(
                    color: Color(0xff1a4d8c), fontSize: 13)),
          ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildTripsTab() {
    final trips = _previewTrips;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSortBy(),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Results',
                style:
                TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            Text('${trips.length} trips',
                style: TextStyle(color: Colors.grey[500], fontSize: 13)),
          ],
        ),
        const SizedBox(height: 12),
        if (trips.isEmpty)
          _emptyState('No public trips match your search.')
        else
          ...trips.take(5).map((t) => _TripPreviewTile(
            title: t['title'] ?? '',
            username: t['user']?['username']?.toString() ?? '',
            days: t['days']?.toString() ?? '?',
            pax: t['pax']?.toString() ?? '?',
            likes: t['likes'] ?? 0,
          )),
        if (trips.length > 5)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('+${trips.length - 5} more',
                style: const TextStyle(
                    color: Color(0xff1a4d8c), fontSize: 13)),
          ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildSortBy() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Sort By',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 10),
        Container(
          padding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(10),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _sort,
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down,
                  color: Color(0xff1a4d8c)),
              items: ['Relevance', 'A-Z', 'Z-A', 'Most Popular']
                  .map((s) =>
                  DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (val) => setState(() => _sort = val!),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBudgetRange() {
    final maxVal = widget.maxPriceRange;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Budget Range',
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 15)),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F0FA),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _budgetMin == 0
                    ? 'Includes Free'
                    : 'RM ${_budgetMin.toInt()} – RM ${_budgetMax.toInt()}',
                style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xff1a4d8c),
                    fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '0 = Free entry locations are always shown',
          style: TextStyle(fontSize: 11, color: Colors.grey[400]),
        ),
        RangeSlider(
          values: RangeValues(
            _budgetMin.clamp(0, maxVal),
            _budgetMax.clamp(0, maxVal),
          ),
          min: 0,
          max: maxVal,
          divisions: maxVal > 0 ? maxVal.toInt().clamp(1, 200) : 10,
          activeColor: const Color(0xff1a4d8c),
          inactiveColor: Colors.grey[200],
          onChanged: (vals) => setState(() {
            _budgetMin = vals.start;
            _budgetMax = vals.end;
          }),
        ),
        Row(
          children: [
            _BudgetBox(label: 'RM', value: _budgetMin.toInt()),
            const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text('—')),
            _BudgetBox(label: 'RM', value: _budgetMax.toInt()),
          ],
        ),
      ],
    );
  }

  Widget _buildInterests() {
    final visible = _visibleInterests;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Interests',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 12),
        visible.isEmpty
            ? Text('No interests match.',
            style: TextStyle(color: Colors.grey[400]))
            : Wrap(
          spacing: 8,
          runSpacing: 8,
          children: visible.map((interest) {
            final name = interest['name'] as String;
            final img = interest['image']?.toString() ?? '';
            final isSel = _interests.contains(name);
            return GestureDetector(
              onTap: () => setState(() {
                if (isSel)
                  _interests.remove(name);
                else
                  _interests.add(name);
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isSel
                      ? const Color(0xFFE8F0FA)
                      : Colors.white,
                  border: Border.all(
                      color: isSel
                          ? const Color(0xff1a4d8c)
                          : Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (img.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Image.network(img,
                            width: 18,
                            height: 18,
                            errorBuilder: (_, __, ___) =>
                            const SizedBox.shrink()),
                      ),
                    Text(name,
                        style: TextStyle(
                            fontSize: 13,
                            color: isSel
                                ? const Color(0xff1a4d8c)
                                : Colors.black87,
                            fontWeight: isSel
                                ? FontWeight.w600
                                : FontWeight.normal)),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  String _priceLabel(dynamic val) {
    final p = double.tryParse(val?.toString() ?? '0') ?? 0;
    return p == 0 ? 'Free' : 'RM ${p.toInt()}';
  }

  Widget _emptyState(String msg) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 20),
    child: Center(
        child: Text(msg,
            style: TextStyle(color: Colors.grey[400]))),
  );
}

class _TripPreviewTile extends StatelessWidget {
  final String title;
  final String username;
  final String days;
  final String pax;
  final int likes;

  const _TripPreviewTile({
    required this.title,
    required this.username,
    required this.days,
    required this.pax,
    required this.likes,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 6,
              offset: const Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F0FA),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.map_outlined,
                color: Color(0xFF1a4d8c), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13)),
                if (username.isNotEmpty)
                  Text('@$username',
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey[500])),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.calendar_today_outlined,
                      size: 11, color: Colors.grey[500]),
                  const SizedBox(width: 3),
                  Text('$days days',
                      style:
                      TextStyle(fontSize: 11, color: Colors.grey[500])),
                ],
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.people_outline,
                      size: 11, color: Color(0xFF1a4d8c)),
                  const SizedBox(width: 3),
                  Text('Pax $pax',
                      style: const TextStyle(
                          fontSize: 11, color: Color(0xFF1a4d8c))),
                  const SizedBox(width: 8),
                  // const Icon(Icons.favorite,
                  //     size: 11, color: Colors.redAccent),
                  // const SizedBox(width: 3),
                  // Text('$likes',
                  //     style: const TextStyle(
                  //         fontSize: 11,
                  //         color: Colors.redAccent,
                  //         fontWeight: FontWeight.w600)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PreviewTile extends StatelessWidget {
  final String name;
  final String subtitle;
  final String imageUrl;
  final String? badge;

  const _PreviewTile({
    required this.name,
    required this.subtitle,
    required this.imageUrl,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 6,
              offset: const Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: imageUrl.isNotEmpty
                ? Image.network(imageUrl,
                width: 52,
                height: 52,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _ph())
                : _ph(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13)),
                if (subtitle.isNotEmpty)
                  Text(subtitle,
                      style: TextStyle(
                          fontSize: 12, color: Colors.grey[500])),
              ],
            ),
          ),
          if (badge != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: badge == 'Free'
                    ? Colors.green.shade50
                    : const Color(0xFFE8F0FA),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(badge!,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: badge == 'Free'
                          ? Colors.green.shade700
                          : const Color(0xff1a4d8c))),
            ),
          ],
        ],
      ),
    );
  }

  Widget _ph() => Container(
      width: 52,
      height: 52,
      color: Colors.grey[200],
      child: const Icon(Icons.image_not_supported,
          color: Colors.grey, size: 18));
}

class _BudgetBox extends StatelessWidget {
  final String label;
  final int value;
  const _BudgetBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(10)),
      child: Row(children: [
        Text(label,
            style: TextStyle(color: Colors.grey[600], fontSize: 13)),
        const SizedBox(width: 8),
        Text('$value',
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 14)),
      ]),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback onMore;
  const _SectionHeader({required this.title, required this.onMore});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87)),
          GestureDetector(
            onTap: onMore,
            child: Row(children: const [
              Text('More',
                  style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF1a4d8c),
                      fontWeight: FontWeight.w500)),
              SizedBox(width: 2),
              Icon(Icons.arrow_forward,
                  size: 14, color: Color(0xFF1a4d8c)),
            ]),
          ),
        ],
      ),
    );
  }
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: Divider(color: Colors.grey.shade200, thickness: 1),
    );
  }
}

class _HorizontalCityList extends StatelessWidget {
  final List<Map<String, dynamic>> cities;
  final bool showState;
  final void Function(Map<String, dynamic>) onTap;

  const _HorizontalCityList({
    required this.cities,
    this.showState = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (cities.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Text('No cities available.',
            style: TextStyle(color: Colors.grey)),
      );
    }
    return SizedBox(
      height: showState ? 210 : 195,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: cities.length,
        itemBuilder: (context, i) {
          final city = cities[i];
          final name = city['city_name'] ?? '';
          final state = city['states']?['state_name']?.toString() ?? '';
          final pic = city['city_pic']?.toString() ?? '';

          return GestureDetector(
            onTap: () => onTap(city),
            child: Container(
              width: 155,
              margin: const EdgeInsets.only(right: 12, bottom: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.07),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16)),
                    child: pic.isNotEmpty
                        ? Image.network(pic,
                        width: 155,
                        height: 120,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            _placeholder(155, 120))
                        : _placeholder(155, 120),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: Colors.black87)),
                        if (showState && state.isNotEmpty)
                          Text(state,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 11, color: Colors.grey[500])),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _placeholder(double w, double h) => Container(
      width: w,
      height: h,
      color: Colors.grey[200],
      child: const Icon(Icons.image_not_supported, color: Colors.grey));
}

class _HorizontalLocationList extends StatelessWidget {
  final List<Map<String, dynamic>> locations;
  final void Function(Map<String, dynamic>) onTap;

  const _HorizontalLocationList({
    required this.locations,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (locations.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Text('No locations available.',
            style: TextStyle(color: Colors.grey)),
      );
    }
    return SizedBox(
      height: 210,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: locations.length,
        itemBuilder: (context, i) {
          final loc = locations[i];
          final name = loc['location_name'] ?? '';
          final city = loc['cities']?['city_name']?.toString() ?? '';
          final pic = loc['location_pic']?.toString() ?? '';
          final price =
              double.tryParse(loc['price_range']?.toString() ?? '0') ?? 0;
          final priceLabel = price == 0 ? 'Free' : 'RM ${price.toInt()}';

          return GestureDetector(
            onTap: () => onTap(loc),
            child: Container(
              width: 155,
              margin: const EdgeInsets.only(right: 12, bottom: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.07),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16)),
                    child: Stack(
                      children: [
                        pic.isNotEmpty
                            ? Image.network(pic,
                            width: 155,
                            height: 115,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _placeholder(155, 115))
                            : _placeholder(155, 115),
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.92),
                                borderRadius: BorderRadius.circular(20)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.location_on,
                                    size: 11, color: Colors.red),
                                const SizedBox(width: 3),
                                Text(
                                  city.length > 8
                                      ? '${city.substring(0, 7)}...'
                                      : city,
                                  style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: price == 0
                                  ? Colors.green.shade600
                                  : const Color(0xff1a4d8c),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(priceLabel,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                    child: Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: Colors.black87)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _placeholder(double w, double h) => Container(
      width: w,
      height: h,
      color: Colors.grey[200],
      child: const Icon(Icons.image_not_supported, color: Colors.grey));
}

class _HorizontalTripList extends StatelessWidget {
  final List<Map<String, dynamic>> trips;
  final void Function(Map<String, dynamic>) onTap;

  const _HorizontalTripList({
    required this.trips,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (trips.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Text('No public trips available.',
            style: TextStyle(color: Colors.grey)),
      );
    }
    return SizedBox(
      height: 175,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: trips.length,
        itemBuilder: (context, i) {
          final trip = trips[i];
          final title = trip['title']?.toString() ?? 'Untitled';
          final username = trip['user']?['username']?.toString() ?? '';
          final days = trip['days']?.toString() ?? '?';
          final pax = trip['pax']?.toString() ?? '?';
          final likes = trip['likes'] ?? 0;

          return GestureDetector(
            onTap: () => onTap(trip),
            child: Container(
              width: 200,
              margin: const EdgeInsets.only(right: 12, bottom: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.07),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F0FA),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.map_outlined,
                              color: Color(0xFF1a4d8c), size: 18),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: Colors.black87,
                                ),
                              ),
                              if (username.isNotEmpty)
                                Text(
                                  '@$username',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey[500],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    const Divider(height: 1),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _TripStat(
                          icon: Icons.calendar_today_outlined,
                          label: '$days days',
                        ),
                        const SizedBox(width: 12),
                        _TripStat(
                          icon: Icons.people_outline,
                          label: 'Pax $pax',
                        ),
                        const Spacer(),
                        // const Icon(Icons.favorite,
                        //     size: 12, color: Colors.redAccent),
                        // const SizedBox(width: 3),
                        // Text(
                        //   '$likes',
                        //   style: const TextStyle(
                        //     fontSize: 11,
                        //     color: Colors.redAccent,
                        //     fontWeight: FontWeight.w600,
                        //   ),
                        // ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TripStat extends StatelessWidget {
  final IconData icon;
  final String label;

  const _TripStat({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: const Color(0xFF1a4d8c)),
        const SizedBox(width: 3),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFF1a4d8c),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
// ── Search Result Tile ───────────────────────────────────────────────────────
class _SearchResultTile extends StatelessWidget {
  final String name;
  final String subtitle;
  final String imageUrl;
  final String? badge;
  final IconData icon;
  final VoidCallback onTap;

  const _SearchResultTile({
    required this.name,
    required this.subtitle,
    required this.imageUrl,
    required this.icon,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        padding: const EdgeInsets.all(12),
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
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: imageUrl.isNotEmpty
                  ? Image.network(
                imageUrl,
                width: 62,
                height: 62,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _placeholder(),
              )
                  : _placeholder(),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(Icons.location_on,
                            size: 12, color: Colors.grey[400]),
                        const SizedBox(width: 3),
                        Text(
                          subtitle,
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey[500]),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 8),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: badge == 'Free'
                      ? Colors.green.shade50
                      : const Color(0xFFE8F0FA),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badge!,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: badge == 'Free'
                          ? Colors.green.shade700
                          : const Color(0xff1a4d8c)),
                ),
              ),
            ],
            const SizedBox(width: 6),
            const Icon(Icons.arrow_forward_ios,
                size: 13, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() => Container(
    width: 62,
    height: 62,
    decoration: BoxDecoration(
      color: Colors.grey[100],
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(icon, color: Colors.grey[400], size: 24),
  );
}