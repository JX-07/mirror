import 'package:flutter/material.dart';

/// Detail screen for a single location (used by Traveler Picks).
class LocationDetailScreen extends StatelessWidget {
  final Map<String, dynamic> location;

  const LocationDetailScreen({super.key, required this.location});

  @override
  Widget build(BuildContext context) {
    final name = location['location_name'] ?? 'Unknown Location';
    final cityName = location['cities']?['city_name']?.toString() ?? 'No City';
    final description = location['description'] ?? 'No description available.';
    final imageUrl = location['location_pic']?.toString() ?? '';

    // Build tag list from location_tags → interests
    final List<Map<String, dynamic>> tagDetails =
    (location['location_tags'] as List? ?? [])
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
          // ── Hero image ──────────────────────────────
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

          // ── Content ─────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1a4d8c))),
                  const SizedBox(height: 6),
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

                  if (tagDetails.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: tagDetails
                          .map((t) => _TagChip(
                          label: t['name']!, imageUrl: t['image']!))
                          .toList(),
                    ),
                  ],

                  const SizedBox(height: 20),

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

                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 16),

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
                  errorBuilder: (_, __, ___) => const SizedBox.shrink()),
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