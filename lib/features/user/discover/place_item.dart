/// Shared data model used by PopularPlacesScreen and other list screens.
class PlaceItem {
  final dynamic id;
  final String name;
  final String subtitle;
  final String imageUrl;
  final Map<String, dynamic>? rawData; // original map for navigation

  const PlaceItem({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.imageUrl,
    this.rawData,
  });
}