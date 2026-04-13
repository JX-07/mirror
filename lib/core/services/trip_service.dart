import 'package:flutter/material.dart';
import 'package:kakitravel/core/services/supabase_service.dart';
import 'package:kakitravel/core/services/auth_service.dart';

class TripService {
  /// Fetches the user's closest upcoming or ongoing trip.
  /// Returns a Map of the trip data, or null if no trip is found.
  static Future<Map<String, dynamic>?> fetchCurrentTrip() async {
    try {
      final client = SupabaseService.client;
      dynamic userId;

      // 1. Get the current user's ID (int8) from AuthService
      if (AuthService.currentUserData != null) {
        userId = AuthService.currentUserData!['id'];
      }

      // If not logged in, return null immediately
      if (userId == null) return null;

      final now = DateTime.now();

      // 2. Query the database
      // We fetch trips to find the one that is currently ongoing or the next upcoming one
      final response = await client
          .from('trip')
          .select('*, states:state(state_name, state_pic)')
          .eq('user', userId)
          .order('trip_date', ascending: true);

      if (response.isNotEmpty) {
        final trips = List<Map<String, dynamic>>.from(response);
        final today = DateTime(now.year, now.month, now.day);
        
        // Find if there's an ongoing trip
        for (var trip in trips) {
          if (trip['trip_date'] != null) {
            final startDate = DateTime.parse(trip['trip_date']);
            final days = trip['days'] ?? 0;
            final endDate = startDate.add(Duration(days: days));
            
            // Trip is ongoing if today is between start and end (inclusive of start)
            if ((startDate.isBefore(today) || startDate.isAtSameMomentAs(today)) && endDate.isAfter(today)) {
              return trip;
            }
          }
        }

        // If no ongoing trip, find the first upcoming one
        for (var trip in trips) {
          if (trip['trip_date'] != null) {
            final startDate = DateTime.parse(trip['trip_date']);
            if (startDate.isAfter(today)) {
              return trip;
            }
          }
        }
      }
      return null; // No trip found

    } catch (e) {
      debugPrint("Error in TripService fetchCurrentTrip: $e");
      return null;
    }
  }

  /// Fetches bookings (attachments) for a specific trip.
  /// Path: trip -> trip_day -> trip_place -> attachment
  static Future<List<Map<String, dynamic>>> fetchTripBookings(int tripId) async {
    try {
      final client = SupabaseService.client;
      
      final response = await client
          .from('trip_place')
          .select('*, trip_day!inner(*)')
          .eq('trip_day.trip', tripId)
          .not('attachment', 'is', null);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint("Error fetching bookings: $e");
      return [];
    }
  }

  /// Fetches a list of highly rated or recent trips to display as "Top Picks".
  static Future<List<Map<String, dynamic>>> fetchTopPicks() async {
    try {
      final client = SupabaseService.client;
      
      // Query only public trips, joining with user and states
      final response = await client
          .from('trip')
          .select('*, user:user(username), states:state(state_name, state_pic)')
          .eq('is_public', true)
          .order('likes', ascending: false)
          .limit(10); 

      return List<Map<String, dynamic>>.from(response);

    } catch (e) {
      debugPrint("Error fetching top picks: $e");
      return [];
    }
  }

  /// Fetches famous locations for the "Places to Visit" section, joining with cities.
  static Future<List<Map<String, dynamic>>> fetchFamousLocations({int? excludeStateId}) async {
    try {
      final client = SupabaseService.client;
      
      // Standard Supabase join: RelationshipName(columns)
      // Assuming 'cities' is the relationship name for the 'city' foreign key.
      final response = await client
          .from('locations')
          .select('*, cities(city_name)')
          .order('likes', ascending: false)
          .limit(10);
          
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint("Error fetching locations: $e");
      return [];
    }
  }
}






