import 'dart:math';
import 'package:flutter/material.dart';
import 'package:kakitravel/core/services/trip_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:kakitravel/features/user/discover/discover.dart';
import 'package:kakitravel/features/user/discover/location_detail.dart';

import '../trips/tripmap.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String spendingFilter = "Overall";

  List<Map<String, dynamic>> _homeLocations = [];
  bool _locationsLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchHomeLocations();
  }

  Future<void> _fetchHomeLocations() async {
    try {
      final response = await Supabase.instance.client
          .from('locations')
          .select(
          'id, location_name, description, location_pic, price_range, address, open_time, closed_time, cities(id, city_name), location_tags(interests(id, name, image))')
          .limit(6);

      setState(() {
        _homeLocations = List<Map<String, dynamic>>.from(response);
        _locationsLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching home locations: $e');
      setState(() => _locationsLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: TripService.fetchCurrentTrip(),
      builder: (context, snapshot) {
        final currentTrip = snapshot.data;
        bool isUpcoming = false;
        bool isOngoing = false;
        
        if (currentTrip != null && currentTrip['trip_date'] != null) {
          final startDate = DateTime.parse(currentTrip['trip_date']);
          final days = currentTrip['days'] ?? 0;
          final endDate = startDate.add(Duration(days: days));
          final now = DateTime.now();
          final today = DateTime(now.year, now.month, now.day);

          // Priority: Ongoing check
          if ((startDate.isBefore(today) || startDate.isAtSameMomentAs(today)) && endDate.isAfter(today)) {
            isOngoing = true;
          } 
          
          // Secondary: Upcoming check (only if not already classified as ongoing)
          if (!isOngoing && startDate.isAfter(today)) {
            isUpcoming = true;
          }
        }

        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          body: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Header Section
                  _buildHeader(context, isUpcoming, isOngoing),
                  
                  const SizedBox(height: 16),

                  // 2. Hero Section
                  isOngoing
                    ? _buildOngoingHero(context, currentTrip!)
                    : (isUpcoming 
                        ? _buildUpcomingHero(context, currentTrip!) 
                        : _buildDefaultHero(context)),

                  const SizedBox(height: 32),

                  // Bookings Section (Only for Ongoing/Upcoming)
                  if (currentTrip != null) _buildBookingsSection(context, currentTrip['id'] as int),

                  const SizedBox(height: 32),

                  // 3. Middle Section: Top Picks or Places to Visit
                  _buildMiddleSection(context, isUpcoming || isOngoing),

                  const SizedBox(height: 16),

                  // 4. Recommendation Cards
                  _locationsLoading
                      ? const SizedBox(
                    height: 210,
                    child: Center(child: CircularProgressIndicator()),
                  )
                      : _buildLocationCards(context, _homeLocations),

                  // 5. Spendings Section (Only for Upcoming or Ongoing)
                  if (isUpcoming || isOngoing) _buildSpendingsSection(context),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, bool isUpcoming, bool isOngoing) {
    String headerText = "Begin Your Adventure";
    if (isOngoing) {
      headerText = "Ongoing";
    } else if (isUpcoming) {
      headerText = "Upcoming";
    }

    return Padding(
      padding: EdgeInsets.only(left: 16.0, right: 16.0, top: 55.0, bottom: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            headerText,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  shadows: [
                    Shadow(offset: const Offset(0, 1), blurRadius: 2, color: Colors.black.withValues(alpha: 0.1)),
                  ],
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildDefaultHero(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          image: const DecorationImage(
            image: AssetImage('assets/images/home_page.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 30),
          child: Column(
            spacing: 5,
            children: [
              Text(
                "Ready to Explore?",
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Theme.of(context).colorScheme.secondary,
                      shadows: [
                        Shadow(offset: const Offset(0, 2), blurRadius: 4, color: Colors.black.withValues(alpha: 0.2)),
                      ],
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                "Let's create your journey now.",
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Theme.of(context).colorScheme.secondary,
                    ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () {},
                icon: Icon(Icons.edit_square, color: Theme.of(context).colorScheme.secondary),
                label: Text(
                  "Start Planning",
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.surface,
                  elevation: 4,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUpcomingHero(BuildContext context, Map<String, dynamic> trip) {
    final stateData = trip['states'];
    final statePic = stateData != null ? stateData['state_pic'] : null;
    final stateName = stateData != null ? stateData['state_name'] : 'Unknown';
    
    // Formatting date
    String formattedDate = "Coming Soon";
    String formattedMonth = "";
    if (trip['trip_date'] != null) {
      final date = DateTime.parse(trip['trip_date']);
      formattedDate = date.day.toString();
      final months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
      formattedMonth = months[date.month - 1];
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Container(
        height: 300,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          image: DecorationImage(
            image: statePic != null ? NetworkImage(statePic) : const AssetImage('assets/images/home_page.png') as ImageProvider,
            fit: BoxFit.cover,
          ),
        ),
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.center,
                  colors: [
                    Theme.of(context).colorScheme.scrim.withValues(alpha: 0.54),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            Positioned(
              top: 16,
              right: 16,
              child: Row(
                children: [
                  _buildCircleIcon(Icons.list),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      final tripId = trip['id'];
                      if (tripId != null) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TripMap(tripId: tripId as int),
                          ),
                        );
                      }
                    },
                    child: _buildCircleIcon(Icons.map),
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 20,
              left: 20,
              right: 20,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        trip['title'] ?? 'No Title',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Theme.of(context).colorScheme.onPrimary,
                              shadows: [
                                Shadow(offset: const Offset(0, 2), blurRadius: 4, color: Colors.black.withValues(alpha: 0.3)),
                              ],
                            ),
                      ),
                      Text(
                        stateName,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onPrimary.withValues(alpha: 0.7),
                            ),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      Text(
                        formattedDate,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Theme.of(context).colorScheme.onPrimary,
                              shadows: [
                                Shadow(offset: const Offset(0, 2), blurRadius: 4, color: Colors.black.withValues(alpha: 0.3)),
                              ],
                            ),
                      ),
                      Text(
                        formattedMonth,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onPrimary,
                              fontWeight: FontWeight.normal,
                            ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCircleIcon(IconData icon) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.8),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
    );
  }

  Widget _buildOngoingHero(BuildContext context, Map<String, dynamic> trip) {
    return _buildUpcomingHero(context, trip);
  }

  Widget _buildBookingsSection(BuildContext context, int tripId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            "Bookings",
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  shadows: [
                    Shadow(offset: const Offset(0, 1), blurRadius: 2, color: Colors.black.withValues(alpha: 0.1)),
                  ],
                ),
          ),
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: TripService.fetchTripBookings(tripId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(height: 180, child: Center(child: CircularProgressIndicator()));
            }
            final bookings = snapshot.data ?? [];
            if (bookings.isEmpty) return const SizedBox.shrink();

            return SizedBox(
              height: 200,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: bookings.length,
                itemBuilder: (context, index) => _buildBookingCard(context, bookings[index]),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildBookingCard(BuildContext context, Map<String, dynamic> booking) {
    final name = booking['attachment_name'] ?? 'Booking';
    final url = booking['attachment'] ?? '';
    final isImage = url.toLowerCase().contains(RegExp(r'\.(jpg|jpeg|png|webp|gif)'));
    
    // Attempt to get date/time from trip_place if available
    String dateTime = "";
    if (booking['time'] != null) {
      dateTime = booking['time'].toString().substring(0, 5); // Assuming HH:mm:ss
    }

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => FullScreenAttachment(url: url, name: name),
          ),
        );
      },
      child: Container(
        width: 160,
        margin: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                child: Container(
                  width: double.infinity,
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: isImage
                      ? Image.network(
                          url,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Icon(Icons.broken_image, color: Theme.of(context).colorScheme.outline),
                        )
                      : Icon(Icons.picture_as_pdf, size: 50, color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          shadows: [
                            Shadow(offset: const Offset(0, 1), blurRadius: 1, color: Colors.black.withValues(alpha: 0.05)),
                          ],
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  if (dateTime.isNotEmpty)
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
                        const SizedBox(width: 4),
                        Text(
                          dateTime,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiddleSection(BuildContext context, bool isUpcoming) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            isUpcoming ? "Places To Visit" : "Top Picks",
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              shadows: [
                Shadow(
                  offset: const Offset(0, 1),
                  blurRadius: 2,
                  color: Colors.black.withValues(alpha: 0.1),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DiscoverScreen(),
                ),
              );
            },
            child: Row(
              children: [
                Text(
                  "More",
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward,
                  color: Theme.of(context).colorScheme.primary,
                  size: 20,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildRecommendationCards(BuildContext context, bool isUpcoming, {int? excludeStateId}) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: isUpcoming 
        ? TripService.fetchFamousLocations(excludeStateId: excludeStateId) 
        : TripService.fetchTopPicks(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(height: 220, child: Center(child: CircularProgressIndicator()));
        }

        if (snapshot.hasError) {
          return SizedBox(height: 100, child: Center(child: Text("Error loading places: ${snapshot.error}")));
        }

        final items = snapshot.data ?? [];
        if (items.isEmpty) {
          return const SizedBox(height: 100, child: Center(child: Text("No recommended places found.")));
        }


        return SizedBox(
          height: 220,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: items.length > 6 ? 6 : items.length,
            itemBuilder: (context, index) {
              final item = items[index];

              if (isUpcoming) {
                final cityName = item['cities'] != null ? item['cities']['city_name'] : 'City';
                return _buildPlaceCard(
                  title: item['location_name'] ?? 'Location',
                  location: cityName,
                  likes: (item['likes'] ?? 0).toString(),
                  imageUrl: item['location_pic'] ?? "https://images.unsplash.com/photo-1590487373397-bb25039366fb",
                );
              } else {

                final username = item['user'] != null ? item['user']['username'] : 'unknown';
                final stateData = item['states'];
                final stateName = stateData != null ? stateData['state_name'] : 'Unknown';
                final statePic = stateData != null ? stateData['state_pic'] : null;

                return _buildTripCard(
                  context,
                  title: item['title'] ?? 'The Graffiti Hunt',
                  location: stateName,
                  user: "@$username",
                  likes: (item['likes'] ?? 0).toString(),
                  people: (item['pax'] ?? 0).toString(),
                  days: "${item['days'] ?? 0} Days",
                  imageUrl: statePic ?? "https://images.unsplash.com/photo-1590487373397-bb25039366fb",
                );
              }
            },
          ),
        );
      },
    );
  }

  Widget _buildPlaceCard({required String title, required String location, required String likes, required String imageUrl}) {
    return Container(
      width: 180,
      margin: const EdgeInsets.only(right: 16),
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PlaceholderDetailScreen(title: title),
            ),
          );
        },
        child: Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Stack(
                children: [
                  Image.network(
                    imageUrl,
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 120,
                      width: double.infinity,
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      child: Icon(Icons.image_not_supported, color: Theme.of(context).colorScheme.outline),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(10)),
                      child: Row(
                        children: [
                          Icon(Icons.location_on, size: 12, color: Theme.of(context).colorScheme.error),
                          Text(
                            location,
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            shadows: [
                              Shadow(offset: const Offset(0, 1), blurRadius: 1, color: Colors.black.withValues(alpha: 0.05)),
                            ],
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          likes,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        Icon(Icons.favorite, size: 14, color: Theme.of(context).colorScheme.error),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLocationCards(
      BuildContext context, List<Map<String, dynamic>> locations) {
    if (locations.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => LocationDetailScreen(location: loc),
              ),
            ),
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
                      top: Radius.circular(16),
                    ),
                    child: Stack(
                      children: [
                        pic.isNotEmpty
                            ? Image.network(
                          pic,
                          width: 155,
                          height: 115,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              _locationPlaceholder(),
                        )
                            : _locationPlaceholder(),

                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.92),
                              borderRadius: BorderRadius.circular(20),
                            ),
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
                                    fontWeight: FontWeight.w600,
                                  ),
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
                            child: Text(
                              priceLabel,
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

                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: Colors.black87,
                      ),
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

  Widget _locationPlaceholder() => Container(
    width: 155,
    height: 115,
    color: Colors.grey[200],
    child: const Icon(Icons.image_not_supported, color: Colors.grey),
  );

  Widget _buildSpendingsSection(BuildContext context) {
    // Data for "Overall" (Multiple trips)
    final List<ChartData> overallData = [
      ChartData(33.12, const Color(0xffEAB34D), "KLGOGO", 17388.00),
      ChartData(26.51, const Color(0xffA63D33), "The Heritage Trail", 13917.75),
      ChartData(25.00, const Color(0xff2A4E8C), "GentingGathering", 13125.00),
      ChartData(15.37, const Color(0xff457B5E), "Rest'NPlayPP", 8069.25),
    ];

    // Data for "Current" (Single trip categories from user image)
    final List<ChartData> currentData = [
      ChartData(40.11, const Color(0xffA63D33), "Accommodation", 1002.75, icon: Icons.bed_rounded),
      ChartData(23.02, const Color(0xff457B5E), "Shopping", 575.50, icon: Icons.shopping_cart_rounded),
      ChartData(16.60, const Color(0xffEAB34D), "Food", 415.00, icon: Icons.restaurant_rounded),
      ChartData(10.04, const Color(0xff2A4E8C), "Transports", 251.00, icon: Icons.directions_car_rounded),
      ChartData(9.87, const Color(0xffF1EDE2), "Activities", 246.75, icon: Icons.local_activity_rounded),
    ];

    final isOverall = spendingFilter == "Overall";
    final activeData = isOverall ? overallData : currentData;
    final totalAmount = isOverall ? 52500.00 : 2500.00;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Spendings",
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      shadows: [
                        Shadow(offset: const Offset(0, 1), blurRadius: 2, color: Colors.black.withValues(alpha: 0.1)),
                      ],
                    ),
              ),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    _buildSpendingToggle("Overall"),
                    _buildSpendingToggle("Current"),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Center(
            child: CustomDonutChart(
              totalAmount: totalAmount,
              data: activeData,
            ),
          ),
          const SizedBox(height: 24),
          _buildSpendingList(activeData),
        ],
      ),
    );
  }

  Widget _buildSpendingToggle(String label, {bool disabled = false}) {
    bool isSelected = spendingFilter == label;
    return GestureDetector(
      onTap: disabled ? null : () => setState(() => spendingFilter = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Theme.of(context).colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: isSelected ? Theme.of(context).colorScheme.onPrimary : (disabled ? Theme.of(context).colorScheme.outline : Theme.of(context).colorScheme.onSurface),
          ),
        ),
      ),
    );
  }

  Widget _buildSpendingList(List<ChartData> data) {
    return Column(
      children: data.map((item) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        child: Column(
          children: [
            Row(
              children: [
                if (item.icon != null)
                  Container(
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(right: 16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(item.icon, color: item.color, size: 24),
                  ),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.label,
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                              shadows: [
                                Shadow(offset: const Offset(0, 1), blurRadius: 1, color: Colors.black.withValues(alpha: 0.05)),
                              ],
                            ),
                          ),
                          Text(
                            "${item.percentage}%",
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  color: Theme.of(context).colorScheme.outline,
                                ),
                          ),
                        ],
                      ),
                      Text(
                        "RM ${item.amount.toStringAsFixed(2).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}",
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
          ],
        ),
      )).toList(),
    );
  }

  Widget _buildTripCard(
    BuildContext context, {
    required String title,
    required String location,
    required String user,
    required String likes,
    required String people,
    required String days,
    required String imageUrl,
  }) {
    return Container(
      width: 250,
      margin: const EdgeInsets.only(right: 16),
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PlaceholderDetailScreen(title: title),
            ),
          );
        },
        child: Card(
          elevation: 4,
          shadowColor: Theme.of(context).colorScheme.shadow,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image with Location Badge
              Stack(
                children: [
                  Image.network(
                    imageUrl,
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        Container(color: Theme.of(context).colorScheme.surfaceContainerHighest, height: 160),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.location_on, color: Theme.of(context).colorScheme.error, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            location,
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              // Content
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.bold,
                            shadows: [
                              Shadow(offset: const Offset(0, 1), blurRadius: 2, color: Colors.black.withValues(alpha: 0.1)),
                            ],
                          ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          user,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                        Row(
                          children: [
                            Text(
                              likes,
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                            ),
                            const SizedBox(width: 4),
                            Icon(Icons.favorite, color: Theme.of(context).colorScheme.error, size: 20),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildTag(context, Icons.people, people),
                        const SizedBox(width: 8),
                        _buildTag(context, Icons.calendar_today, days),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTag(BuildContext context, IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                ),
          ),
        ],
      ),
    );
  }
}

class ChartData {
  final double percentage;
  final Color color;
  final String label;
  final double amount;
  final IconData? icon;
  ChartData(this.percentage, this.color, this.label, this.amount, {this.icon});
}

class CustomDonutChart extends StatelessWidget {
  final double totalAmount;
  final List<ChartData> data;

  const CustomDonutChart({super.key, required this.totalAmount, required this.data});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 250,
      width: 250,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(220, 220),
            painter: DonutPainter(data),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Total",
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Theme.of(context).colorScheme.outline,
                    ),
              ),
              Text(
                "RM ${totalAmount.toStringAsFixed(2)}",
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class DonutPainter extends CustomPainter {
  final List<ChartData> data;
  DonutPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    double startAngle = -3.14159 / 2;
    const double strokeWidth = 30;
    final rect = Rect.fromLTRB(strokeWidth / 2, strokeWidth / 2, size.width - strokeWidth / 2, size.height - strokeWidth / 2);

    for (var segment in data) {
      final sweepAngle = (segment.percentage / 100) * 2 * 3.14159;
      final paint = Paint()
        ..color = segment.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(rect, startAngle, sweepAngle, false, paint);

      // Draw percentage text
      final labelAngle = startAngle + sweepAngle / 2;
      final x = size.width / 2 + (size.width / 2 + 30) * cos(labelAngle);
      final y = size.height / 2 + (size.height / 2 + 30) * sin(labelAngle);

      final textSpan = TextSpan(
        text: "${segment.percentage}%",
        style: TextStyle(
          color: segment.color,
          // Since this is drawn directly on canvas, we keep simple styling but use custom values
        ),
      );
      final textPainter = TextPainter(text: textSpan, textDirection: TextDirection.ltr);
      textPainter.layout();
      textPainter.paint(canvas, Offset(x - textPainter.width / 2, y - textPainter.height / 2));

      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}

class PlaceholderDetailScreen extends StatelessWidget {
  final String title;
  const PlaceholderDetailScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          title,
          style: TextStyle(
            shadows: [
              Shadow(offset: const Offset(0, 1), blurRadius: 2, color: Colors.black.withValues(alpha: 0.15)),
            ],
          ),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.map_outlined, size: 80, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 16),
            Text(
              "Exploring $title",
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Theme.of(context).colorScheme.onSurface),
            ),
            const SizedBox(height: 8),
            Text(
              "This page is under development.",
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class FullScreenAttachment extends StatelessWidget {
  final String url;
  final String name;
  const FullScreenAttachment({super.key, required this.url, required this.name});

  @override
  Widget build(BuildContext context) {
    final isImage = url.toLowerCase().contains(RegExp(r'\.(jpg|jpeg|png|webp|gif)'));

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          name,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                shadows: [
                  Shadow(offset: const Offset(0, 1), blurRadius: 2, color: Colors.black.withValues(alpha: 0.1)),
                ],
              ),
        ),
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.primary,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            height: 1.0,
          ),
        ),
      ),
      body: Center(
        child: isImage
            ? InteractiveViewer(
                child: Image.network(
                  url,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) => Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, color: Theme.of(context).colorScheme.error, size: 48),
                      const SizedBox(height: 16),
                      Text(
                        "Error loading image",
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Theme.of(context).colorScheme.onSurface),
                      ),
                    ],
                  ),
                ),
              )
            : SfPdfViewer.network(
                url,
                canShowPaginationDialog: true,
              ),
      ),
    );
  }
}
