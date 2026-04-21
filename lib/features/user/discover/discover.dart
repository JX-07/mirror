import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:kakitravel/features/user/discover/city_detail.dart';
import 'package:kakitravel/features/user/discover/location_detail.dart';
import 'package:kakitravel/features/user/discover/popular_place.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _allCities = [];
  List<Map<String, dynamic>> _allLocations = [];
  List<Map<String, dynamic>> _availableInterests = [];
  bool _isLoading = true;

  // ── Applied filter state ────────────────────────────
  String _sortBy = 'Relevance';
  List<String> _selectedInterests = [];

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
          'id, location_name, description, location_pic, cities(id, city_name), location_tags(interests(id, name, image))');

      final interests = await Supabase.instance.client
          .from('interests')
          .select('id, name, image');

      setState(() {
        _allCities = List<Map<String, dynamic>>.from(cities);
        _allLocations = List<Map<String, dynamic>>.from(locations);
        _availableInterests = List<Map<String, dynamic>>.from(interests);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Fetch error: $e');
      setState(() => _isLoading = false);
    }
  }

  // ── Filtered lists ──────────────────────────────────
  List<Map<String, dynamic>> get _filteredCities {
    final q = _searchController.text.toLowerCase();
    var list = _allCities
        .where((c) =>
        c['city_name'].toString().toLowerCase().contains(q))
        .toList();
    if (_sortBy == 'A-Z') {
      list.sort((a, b) => a['city_name']
          .toString()
          .compareTo(b['city_name'].toString()));
    } else if (_sortBy == 'Z-A') {
      list.sort((a, b) => b['city_name']
          .toString()
          .compareTo(a['city_name'].toString()));
    }
    return list;
  }

  List<Map<String, dynamic>> get _filteredLocations {
    final q = _searchController.text.toLowerCase();
    return _allLocations.where((loc) {
      final nameMatch = loc['location_name']
          .toString()
          .toLowerCase()
          .contains(q);
      final interestMatch = _selectedInterests.isEmpty ||
          (loc['location_tags'] as List? ?? []).any((t) =>
              _selectedInterests
                  .contains(t['interests']?['name']));
      return nameMatch && interestMatch;
    }).toList();
  }

  // ── Open filter sheet ───────────────────────────────
  void _showFilterSheet() async {
    final result = await showModalBottomSheet<_FilterResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FilterSheet(
        availableInterests: _availableInterests,
        initialSort: _sortBy,
        initialInterests: _selectedInterests,
      ),
    );

    if (result != null) {
      setState(() {
        _sortBy = result.sortBy;
        _selectedInterests = result.selectedInterests;
      });
    }
  }

  // ── Build ───────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final topCities = _filteredCities.take(6).toList();
    final travelerPicks = _filteredLocations.take(6).toList();
    final tripsForYou = _filteredCities.reversed.take(6).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : CustomScrollView(
          slivers: [
            // ── Search + Filter ──────────────────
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
                    // Filter icon
                    GestureDetector(
                      onTap: _showFilterSheet,
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: _selectedInterests.isNotEmpty
                              ? const Color(0xff1a4d8c)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.grey.shade200),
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
                                color: _selectedInterests.isNotEmpty
                                    ? Colors.white
                                    : Colors.grey[600],
                                size: 20),
                            if (_selectedInterests.isNotEmpty)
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

            // ── Top Cities ───────────────────────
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
                        subtitle: c['states']
                        ?['state_name']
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

            // ── Traveler Picks ───────────────────
            SliverToBoxAdapter(
              child: _SectionHeader(
                title: 'Traveler Picks',
                onMore: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PopularPlacesScreen(
                      title: 'Traveler Picks',
                      items: _allLocations
                          .map((loc) => PlaceItem(
                        id: loc['id'],
                        name: loc['location_name'] ?? '',
                        subtitle: loc['cities']
                        ?['city_name']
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

            // ── Trips For You ────────────────────
            SliverToBoxAdapter(
              child: _SectionHeader(
                title: 'Trips For You',
                onMore: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PopularPlacesScreen(
                      title: 'Trips For You',
                      items: _allCities
                          .map((c) => PlaceItem(
                        id: c['id'],
                        name: c['city_name'] ?? '',
                        subtitle: c['states']
                        ?['state_name']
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
                cities: tripsForYou,
                onTap: (city) => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => CityDetailScreen(city: city)),
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// FILTER RESULT  (returned from sheet)
// ─────────────────────────────────────────────

class _FilterResult {
  final String sortBy;
  final List<String> selectedInterests;
  const _FilterResult({required this.sortBy, required this.selectedInterests});
}

// ─────────────────────────────────────────────
// FILTER SHEET  — proper StatefulWidget so
// setState() inside always rebuilds correctly
// ─────────────────────────────────────────────

class _FilterSheet extends StatefulWidget {
  final List<Map<String, dynamic>> availableInterests;
  final String initialSort;
  final List<String> initialInterests;

  const _FilterSheet({
    required this.availableInterests,
    required this.initialSort,
    required this.initialInterests,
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
    _budgetMin = 0;
    _budgetMax = 1000;
    _interests = List.from(widget.initialInterests);
  }

  void _reset() {
    setState(() {
      _sort = 'Relevance';
      _budgetMin = 0;
      _budgetMax = 1000;
      _interests = [];
    });
  }

  void _apply() {
    Navigator.pop(
      context,
      _FilterResult(sortBy: _sort, selectedInterests: _interests),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          // Handle bar
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 12),

          // Header row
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

          // Fake search bar
          Padding(
            padding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: TextField(
              readOnly: true,
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
                hintText: 'Search',
                hintStyle: TextStyle(color: Colors.grey[400]),
                filled: true,
                fillColor: Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none),
              ),
            ),
          ),

          // Tabs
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

          // Scrollable body
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sort By
                  const Text('Sort By',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 2),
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
                        items: [
                          'Relevance',
                          'A-Z',
                          'Z-A',
                          'Most Popular'
                        ]
                            .map((s) => DropdownMenuItem(
                            value: s, child: Text(s)))
                            .toList(),
                        onChanged: (val) =>
                            setState(() => _sort = val!),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Budget Range
                  const Text('Budget Range',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 10),
                  RangeSlider(
                    values: RangeValues(_budgetMin, _budgetMax),
                    min: 0,
                    max: 1000,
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

                  const SizedBox(height: 24),

                  // Interests
                  const Text('Interests',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 12),
                  widget.availableInterests.isEmpty
                      ? Text('No interests loaded.',
                      style: TextStyle(color: Colors.grey[400]))
                      : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children:
                    widget.availableInterests.map((interest) {
                      final name = interest['name'] as String;
                      final img =
                          interest['image']?.toString() ?? '';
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
                                  padding: const EdgeInsets.only(
                                      right: 6),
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

                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),

          // Apply button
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
}

// ─────────────────────────────────────────────
// SHARED HELPER WIDGETS
// ─────────────────────────────────────────────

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
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
        const SizedBox(width: 8),
        Text('$value',
            style:
            const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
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
              Icon(Icons.arrow_forward, size: 14, color: Color(0xFF1a4d8c)),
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

// ─────────────────────────────────────────────
// HORIZONTAL CITY LIST  — with shadow + border
// ─────────────────────────────────────────────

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

// ─────────────────────────────────────────────
// HORIZONTAL LOCATION LIST  — with shadow + border + onTap
// ─────────────────────────────────────────────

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
      height: 195,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: locations.length,
        itemBuilder: (context, i) {
          final loc = locations[i];
          final name = loc['location_name'] ?? '';
          final city = loc['cities']?['city_name']?.toString() ?? '';
          final pic = loc['location_pic']?.toString() ?? '';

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
                            height: 120,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _placeholder(155, 120))
                            : _placeholder(155, 120),
                        // City tag overlay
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