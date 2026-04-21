class PlaceItem {
  final dynamic id;
  final String name;
  final String subtitle;
  final String imageUrl;
  final Map<String, dynamic>? rawData;

  const PlaceItem({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.imageUrl,
    this.rawData,
  });
}