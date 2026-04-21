import 'package:flutter/material.dart';

class LocationDetailScreen extends StatelessWidget {
  final Map<String, dynamic> location;

  const LocationDetailScreen({super.key, required this.location});

  String _formatTime(dynamic timeString) {
    if (timeString == null || timeString.toString().isEmpty) return 'N/A';
    try {
      final parts = timeString.toString().split(':');
      int hour = int.parse(parts[0]);
      final minute = parts[1];
      String period = hour >= 12 ? 'PM' : 'AM';
      if (hour > 12) hour -= 12;
      if (hour == 0) hour = 12;
      return "$hour${minute == '00' ? '' : ':$minute'} $period";
    } catch (e) {
      return timeString.toString();
    }
  }

  String _formatPrice(dynamic price) {
    if (price == null ||
        price.toString() == '0' ||
        price.toString().isEmpty) {
      return 'Free';
    }
    return 'RM ${double.tryParse(price.toString())?.toStringAsFixed(0) ?? price}';
  }

  @override
  Widget build(BuildContext context) {
    final name = location['location_name'] ?? 'Unknown Location';
    final cityName =
        location['cities']?['city_name']?.toString() ?? 'No City';
    final description =
        location['description'] ?? 'No description available.';
    final imageUrl = location['location_pic']?.toString() ?? '';
    final address = location['address']?.toString() ?? '';
    final openTime = location['open_time'];
    final closedTime = location['closed_time'];
    final priceRange = location['price_range'];
    final priceLabel = _formatPrice(priceRange);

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
          // Hero Image AppBar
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

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name
                  Text(name,
                      style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1a4d8c))),
                  const SizedBox(height: 6),

                  // City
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

                  // Tags
                  if (tagDetails.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: tagDetails
                          .map((t) => _TagChip(
                          label: t['name']!,
                          imageUrl: t['image']!))
                          .toList(),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // ── Price + Hours row ──────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: _InfoCard(
                          icon: Icons.attach_money_rounded,
                          iconColor: priceLabel == 'Free'
                              ? Colors.green
                              : const Color(0xFF1a4d8c),
                          label: 'Entry Fee',
                          value: priceLabel,
                          valueColor: priceLabel == 'Free'
                              ? Colors.green
                              : const Color(0xFF1a4d8c),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _InfoCard(
                          icon: Icons.access_time_rounded,
                          iconColor: const Color(0xFF1a4d8c),
                          label: 'Hours',
                          value:
                          '${_formatTime(openTime)} – ${_formatTime(closedTime)}',
                        ),
                      ),
                    ],
                  ),

                  // ── Address (full width) ───────────────────
                  if (address.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.place_rounded,
                              size: 18, color: Colors.redAccent),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                const Text('Address',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey,
                                        fontWeight: FontWeight.w500)),
                                const SizedBox(height: 3),
                                Text(address,
                                    style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.black87,
                                        height: 1.4)),
                              ],
                            ),
                          ),
                        ],
                      ),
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
                              fontSize: 15,
                              fontWeight: FontWeight.w600)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1a4d8c),
                        foregroundColor: Colors.white,
                        padding:
                        const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 16),

                  // About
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

// ─── Info Card ──────────────────────────────────────
class _InfoCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 11,
                        color: Colors.grey,
                        fontWeight: FontWeight.w500)),
                const SizedBox(height: 3),
                Text(value,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: valueColor ?? Colors.black87)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Tag Chip ───────────────────────────────────────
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
                  errorBuilder: (_, __, ___) =>
                  const SizedBox.shrink()),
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