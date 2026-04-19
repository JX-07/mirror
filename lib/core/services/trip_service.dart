import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:kakitravel/core/services/supabase_service.dart';

class TripService {
  static final _client = SupabaseService.client;

  static Future<Map<String, dynamic>> getTripDetail(String tripId) async {
    return await _client
        .from('trip')
        .select('*, states(state_name, state_pic)')
        .eq('id', tripId)
        .single();
  }

  static Future<void> updateTrip(String tripId, Map<String, dynamic> data) async {
    await _client.from('trip').update(data).eq('id', tripId);
  }

  static Future<List<Map<String, dynamic>>> getGallery(String tripId) async {
    final response = await _client
        .from('trip_gallery')
        .select('*, trip_place!inner(trip, location(location_name)), user(username)')
        .eq('trip_place.trip', tripId);
    return List<Map<String, dynamic>>.from(response);
  }

  static Future<List<Map<String, dynamic>>> getMembers(String tripId) async {
    final response = await _client
        .from('trip_member')
        .select('*, user(username, profile_pic)')
        .eq('trip', tripId);
    return List<Map<String, dynamic>>.from(response);
  }

  static Future<List<Map<String, dynamic>>> getPlaces(String tripId, int day) async {
    final response = await _client
        .from('trip_place')
        .select('*, location(*, cities(*))')
        .eq('trip', tripId)
        .eq('day', day)
        .order('order', ascending: true);
    return List<Map<String, dynamic>>.from(response);
  }

  static Future<void> updatePlace(String placeId, Map<String, dynamic> data) async {
    await _client.from('trip_place').update(data).eq('id', placeId);
  }

  static Future<void> deletePlace(String placeId, List<Map<String, dynamic>> currentPlaces) async {
    final deletedPlace = currentPlaces.firstWhere((p) => p['id'].toString() == placeId);
    final deletedOrder = deletedPlace['order'];

    await _client.from('trip_place').delete().eq('id', placeId);

    // Reorder remaining places
    final remainingPlaces = currentPlaces.where((p) => p['id'].toString() != placeId && p['order'] > deletedOrder).toList();
    for (var p in remainingPlaces) {
      await _client
          .from('trip_place')
          .update({'order': p['order'] - 1})
          .eq('id', p['id']);
    }
  }

  static Future<void> addPlace(String tripId, int day, String locationId, int order) async {
    await _client.from('trip_place').insert({
      'trip': tripId,
      'day': day,
      'location': locationId,
      'order': order,
    });
  }

  static Future<List<Map<String, dynamic>>> getLocations() async {
    final response = await _client.from('locations').select('*, cities(city_name)');
    return List<Map<String, dynamic>>.from(response);
  }

  static Future<Map<String, String?>> getRouteInfo(List<dynamic> prevCoords, List<dynamic> currCoords) async {
    try {
      final url = 'http://router.project-osrm.org/route/v1/driving/${prevCoords[0]},${prevCoords[1]};${currCoords[0]},${currCoords[1]}?overview=false';
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final route = data['routes'][0];
          final d = route['distance'] / 1000.0;
          final t = route['duration'] / 60.0;
          return {
            'distance': '${d.toStringAsFixed(1)} km',
            'duration': '${t.toInt()} min',
          };
        }
      }
    } catch (e) {
      print('OSRM Error: $e');
    }
    return {'distance': null, 'duration': null};
  }

  static Future<void> deleteTrip(String tripId) async {
    // Helper to get all attachments and gallery images first for bucket cleanup
    final placesResponse = await _client.from('trip_place').select('attachment').eq('trip', tripId);
    final attachments = (placesResponse as List).map((e) => e['attachment']?.toString()).where((e) => e != null).toList();
    
    final galleryResponse = await _client.from('trip_gallery').select('pic').filter('trip_place.trip', 'eq', tripId);
    final galleryPics = (galleryResponse as List).map((e) => e['pic']?.toString()).where((e) => e != null).toList();

    String getPath(String url) {
      final uri = Uri.parse(url);
      final segments = uri.pathSegments;
      final bucketIndex = segments.indexOf('kakitravel');
      return segments.sublist(bucketIndex + 1).join('/');
    }

    List<String> toDelete = [];
    for (var url in attachments) toDelete.add(getPath(url!));
    for (var url in galleryPics) toDelete.add(getPath(url!));

    if (toDelete.isNotEmpty) {
      await _client.storage.from('kakitravel').remove(toDelete);
    }

    // Cascade delete in DB (assuming policies/triggers or manual)
    await _client.from('trip_member').delete().eq('trip', tripId);
    await _client.from('trip_place').delete().eq('trip', tripId);
    await _client.from('trip').delete().eq('id', tripId);
  }
}
