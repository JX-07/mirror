import 'package:flutter/material.dart';
import 'package:kakitravel/core/services/supabase_service.dart';
import 'package:kakitravel/core/services/auth_service.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';

class TripService {
  static final _client = SupabaseService.client;

  /// Fetches the user's closest upcoming or ongoing trip.
  /// Returns a Map of the trip data, or null if no trip is found.
    static Future<Map<String, dynamic>?> fetchCurrentTrip() async {
      try {
        dynamic userId = AuthService.currentUserId;

        // If not logged in, return null immediately
        if (userId == null) return null;

        final now = DateTime.now();

        // 2. Query trip_members instead of trip to include joined trips
        final response = await _client
            .from('trip_members')
            .select('trip(*, states:state(state_name, state_pic))')
            .eq('user', userId);

        if (response.isNotEmpty) {
          final trips = response
              .where((m) => m['trip'] != null)
              .map((m) => m['trip'] as Map<String, dynamic>)
              .toList();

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

          // Sort trips to find the first upcoming one
          trips.sort((a, b) => (a['trip_date'] ?? '').compareTo(b['trip_date'] ?? ''));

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

    /// Fetches all trips where the user is an 'Owner' or 'Editor'.
    static Future<List<Map<String, dynamic>>> fetchManageableTrips() async {
      try {
        final userId = AuthService.currentUserId;
        if (userId == null) return [];

        final response = await _client
            .from('trip_members')
            .select('access, trip(*, states:state(state_name))')
            .filter('access', 'in', '("Owner","Editor")')
            .eq('user', userId);

        return List<Map<String, dynamic>>.from(response);
      } catch (e) {
        debugPrint("Error fetching manageable trips: $e");
        return [];
      }
    }

    /// Fetches bookings (attachments) for a specific trip.
    /// Path: trip -> trip_day -> trip_place -> attachment
    static Future<List<Map<String, dynamic>>> fetchTripBookings(int tripId) async {
      try {

        final response = await _client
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
      
      // Query only public trips, joining with user and states
      final response = await _client
          .from('trip')
          .select('*, user:user(username), states:state(state_name, state_pic)')
          .eq('is_public', true)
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
      
      // Standard Supabase join: RelationshipName(columns)
      // Assuming 'cities' is the relationship name for the 'city' foreign key.
      final response = await _client
          .from('locations')
          .select('*, cities(city_name)')
          .limit(10);
          
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint("Error fetching locations: $e");
      return [];
    }
  }

  static Future<Map<String, dynamic>> getTripDetail(int tripId) async {
    return await _client
        .from('trip')
        .select('*, states(state_name, state_pic)')
        .eq('id', tripId)
        .single();
  }

  static Future<void> updateTrip(int tripId, Map<String, dynamic> data) async {
    await _client.from('trip').update(data).eq('id', tripId);
  }

  static Future<void> shiftTripDays(int tripId, DateTime newStartDate) async {
    // 1. Get all existing days for this trip, ordered by date
    final days = await _client
        .from('trip_day')
        .select('id, date')
        .eq('trip', tripId)
        .order('date', ascending: true);

    if (days.isEmpty) return;

    // 2. Update each day's date relative to the new start date
    for (int i = 0; i < days.length; i++) {
      final newDate = newStartDate.add(Duration(days: i));
      final newDateStr = newDate.toIso8601String().split('T')[0];

      await _client
          .from('trip_day')
          .update({'date': newDateStr})
          .eq('id', days[i]['id']);
    }
  }

  static Future<List<Map<String, dynamic>>> getGallery(int tripId) async {
    final response = await _client
        .from('trip_gallery')
        .select('*, trip_place!inner(day, location(location_name), trip_day!inner(trip)), user(username)')
        .eq('trip_place.trip_day.trip', tripId);
    return List<Map<String, dynamic>>.from(response);
  }

  static Future<List<Map<String, dynamic>>> getMembers(int tripId) async {
    final response = await _client
        .from('trip_members')
        .select('*, user(id, username, profile_pic)')
        .eq('trip', tripId);
    return List<Map<String, dynamic>>.from(response);
  }

  static Future<List<Map<String, dynamic>>> getPlaces(int tripId, int dayNumber) async {
    // 1. Calculate the specific date for the given dayNumber
    final tripResponse = await _client
        .from('trip')
        .select('trip_date')
        .eq('id', tripId)
        .single();

    final DateTime startDate = DateTime.parse(tripResponse['trip_date']);
    final targetDate = startDate.add(Duration(days: dayNumber - 1));
    final dateStr = targetDate.toIso8601String().split('T')[0];

    // 2. Resolve the trip_day ID (int8) for this specific date
    final dayResponse = await _client
        .from('trip_day')
        .select('id')
        .eq('trip', tripId)  // trip_day.trip → trip.id (int8)
        .eq('date', dateStr)
        .maybeSingle();

    if (dayResponse == null) return [];

    final int dayId = dayResponse['id'] as int;

    // 3. Fetch places using the dayId (trip_place.day → trip_day.id int8)
    final response = await _client
        .from('trip_place')
        .select('*, location(*, cities(*))')
        .eq('day', dayId)
        .order('order', ascending: true);

    return List<Map<String, dynamic>>.from(response);
  }

  static Future<void> updatePlace(int placeId, Map<String, dynamic> data) async {
    await _client.from('trip_place').update(data).eq('id', placeId);
  }

  static Future<void> deletePlace(int placeId, List<Map<String, dynamic>> currentPlaces) async {
    final deletedPlace = currentPlaces.firstWhere((p) => p['id'] as int == placeId);
    final deletedOrder = deletedPlace['order'] as int;

    await _client.from('trip_place').delete().eq('id', placeId);

    // Reorder remaining places
    final remainingPlaces = currentPlaces
        .where((p) => p['id'] as int != placeId && (p['order'] as int) > deletedOrder)
        .toList();
    for (var p in remainingPlaces) {
      await _client
          .from('trip_place')
          .update({'order': (p['order'] as int) - 1})
          .eq('id', p['id'] as int);
    }
  }

  static Future<void> addPlace({
    required int dayId,      // trip_day.id (int8)
    required int locationId, // location.id (int8)
    required int order,
  }) async {
    await _client.from('trip_place').insert({
      'day': dayId,
      'location': locationId,
      'order': order,
    });
  }

  static Future<List<Map<String, dynamic>>> getLocations() async {
    final response = await _client.from('locations').select('*, cities(city_name)');
    return List<Map<String, dynamic>>.from(response);
  }

  static Future<Map<String, String?>> getRouteInfo(
      List<dynamic> prevCoords,
      List<dynamic> currCoords,
      {String mode = 'driving'}) async {
    try {
      // Map your UI transport names to OSRM profiles
      String osrmProfile;
      switch (mode.toLowerCase()) {
        case 'walk': osrmProfile = 'foot'; break;
        case 'bike': osrmProfile = 'bicycle'; break;
        default: osrmProfile = 'driving'; // Covers 'Car', 'Bus', etc.
      }

      // Notice the profile change in the URL: /route/v1/{profile}/
      final url = 'http://router.project-osrm.org/route/v1/$osrmProfile/'
          '${prevCoords[1]},${prevCoords[0]};${currCoords[1]},${currCoords[0]}?overview=false';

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

  static Future<void> addDay(int tripId, int dayNumber) async {
    // 1. Get trip start date
    final tripResponse = await _client
        .from('trip')
        .select('trip_date')
        .eq('id', tripId)
        .single();

    final DateTime startDate = DateTime.parse(tripResponse['trip_date']);
    final targetDate = startDate.add(Duration(days: dayNumber - 1));
    final dateStr = targetDate.toIso8601String().split('T')[0];

    // 2. Update total days in trip table
    await _client.from('trip').update({'days': dayNumber}).eq('id', tripId);

    // 3. Insert into trip_day (trip_day.trip → trip.id int8)
    await _client.from('trip_day').insert({
      'trip': tripId,
      'date': dateStr,
    });
  }

  static Future<void> uploadGalleryImage(int tripId, String filePath, int tripPlaceId) async {
    final file = File(filePath);
    final ext = filePath.split('.').last;
    final path = 'gallery/${DateTime.now().millisecondsSinceEpoch}.$ext';

    await _client.storage.from('kakitravel').upload(path, file);
    final url = _client.storage.from('kakitravel').getPublicUrl(path);

    // trip_gallery.trip_place → trip_place.id (int8)
    await _client.from('trip_gallery').insert({
      'pic': url,
      'trip_place': tripPlaceId,
      'upload_by': AuthService.currentUserId,
    });
  }

  static Future<void> deleteGalleryImage(int imageId, String imageUrl) async {
    try {
      // 1. Extract the storage path from the URL
      final uri = Uri.parse(imageUrl);
      final segments = uri.pathSegments;
      final bucketIndex = segments.indexOf('kakitravel');
      final path = segments.sublist(bucketIndex + 1).join('/');

      // 2. Remove from Storage
      await _client.storage.from('kakitravel').remove([path]);

      // 3. Remove from Database
      await _client.from('trip_gallery').delete().eq('id', imageId);
    } catch (e) {
      print('Error deleting gallery image: $e');
      rethrow;
    }
  }

  static Future<void> deleteTrip(int tripId) async {
    try {
      // 1. Get all trip_day IDs (int8) for this trip
      final daysResponse = await _client
          .from('trip_day')
          .select('id')
          .eq('trip', tripId); // trip_day.trip → trip.id (int8)

      final List<int> dayIds =
      daysResponse.map<int>((d) => d['id'] as int).toList();

      if (dayIds.isNotEmpty) {
        // 2. Fetch trip_place IDs and file paths for Storage cleanup
        //    trip_place.day → trip_day.id (int8)
        final filesResponse = await _client
            .from('trip_place')
            .select('id, attachment, trip_gallery(pic)')
            .inFilter('day', dayIds);

        final List<String> toDelete = [];
        final List<int> placeIds = [];

        for (var row in filesResponse) {
          placeIds.add(row['id'] as int);

          if (row['attachment'] != null) {
            final p = _getPath(row['attachment'] as String);
            if (p.isNotEmpty) toDelete.add(p);
          }
          final gallery = row['trip_gallery'] as List?;
          if (gallery != null) {
            for (var item in gallery) {
              final p = _getPath(item['pic'] as String);
              if (p.isNotEmpty) toDelete.add(p);
            }
          }
        }

        // 3. Remove files from Storage
        if (toDelete.isNotEmpty) {
          await _client.storage.from('kakitravel').remove(toDelete);
        }

        // 4. Database Deletion — children before parents

        // Step A: Delete trip_gallery rows linked to those places
        //         trip_gallery.trip_place → trip_place.id (int8)
        if (placeIds.isNotEmpty) {
          await _client
              .from('trip_gallery')
              .delete()
              .inFilter('trip_place', placeIds);
        }

        // Step B: Delete trip_place rows (trip_place.day → trip_day.id int8)
        await _client
            .from('trip_place')
            .delete()
            .inFilter('day', dayIds);
      }

      // Step C: Delete trip_member records
      await _client.from('trip_members').delete().eq('trip', tripId);

      // Step D: Delete trip_day records (trip_day.trip → trip.id int8)
      await _client.from('trip_day').delete().eq('trip', tripId);

      // Step E: Finally, delete the Trip record
      await _client.from('trip').delete().eq('id', tripId);
    } catch (e) {
      print('Error deleting trip: $e');
      rethrow;
    }
  }

  static Future<List<Map<String, dynamic>>> getTripMembersRows(dynamic tripId) async {
    final response = await _client
        .from('trip_members')
        .select('*, user(username, profile_pic)')
        .eq('trip', tripId);
    return List<Map<String, dynamic>>.from(response);
  }

  static Future<Map<String, dynamic>?> getTripOwner(dynamic tripId) async {
    final response = await _client
        .from('trip')
        .select('user, user!user(username, profile_pic)')
        .eq('id', tripId)
        .maybeSingle();
    return response;
  }

  static Future<void> updateMemberAccess(dynamic memberId, String access) async {
    await _client.from('trip_members').update({'access': access}).eq('id', memberId);
  }

  static Future<void> removeMember(dynamic memberId) async {
    await _client.from('trip_members').delete().eq('id', memberId);
  }

  static Future<Map<String, dynamic>?> getTripByToken(String token) async {
    return await _client
        .from('trip')
        .select('id, user, invite_token')
        .eq('invite_token', token)
        .maybeSingle();
  }

  static Future<void> addMember(dynamic userId, dynamic tripId, String access) async {
    await _client.from('trip_members').insert({
      'user': userId,
      'trip': tripId,
      'access': access,
    });
  }

  static Future<Map<String, dynamic>> fetchPublicTripPreview(dynamic tripId) async {
    final id = tripId is String ? int.parse(tripId) : tripId as int;

    // 1. Get Trip Detail with User and State
    final trip = await _client
        .from('trip')
        .select('*, states:state(state_name, state_pic), user:user(username)')
        .eq('id', id)
        .single();

    // 2. Get Member Count
    final List<Map<String, dynamic>> membersList = await TripService.getTripMembersRows(id);
    final int membersCount = membersList.length;

    // 3. Get Total Expenses
    final expensesResponse = await _client
        .from('expense')
        .select('total')
        .eq('trip', id);

    double totalExpense = 0;
    if (expensesResponse != null) {
      for (var row in expensesResponse) {
        totalExpense += (row['total'] as num).toDouble();
      }
    }

    // 4. Get Gallery
    final galleryRes = await _client
        .from('trip_gallery')
        .select('*, trip_place!inner(day, location(location_name), trip_day!inner(trip)), user(username)')
        .eq('trip_place.trip_day.trip', id);

    // 5. Get All Places for the trip (to link new photos)
    final placesRes = await _client
        .from('trip_place')
        .select('*, location(location_name), trip_day!inner(trip)')
        .eq('trip_day.trip', id);

    return {
      ...trip,
      'members_count': membersCount,
      'total_expense': totalExpense,
      'gallery': galleryRes ?? [],
      'places': placesRes ?? [],
    };
  }

  static String _getPath(String url) {
    try {
      final uri = Uri.parse(url);
      final segments = uri.pathSegments;
      final index = segments.indexOf('kakitravel');
      return index != -1 ? segments.sublist(index + 1).join('/') : '';
    } catch (_) {
      return '';
    }
  }

  static Future<Map<String, dynamic>> getTripExpenses(int tripId) async {
    // Get the expense ID and total for this trip
    final expenseResponse = await _client
        .from('expense')
        .select('id, total')
        .eq('trip', tripId)
        .maybeSingle();

    if (expenseResponse == null) return {'details': [], 'total': 0.0};

    final int expenseId = expenseResponse['id'];
    final double total = (expenseResponse['total'] ?? 0.0).toDouble();

    // Fetch all expense details for this expense record
    final details = await _client
        .from('expense_detail')
        .select('*, paid_by_member:trip_members!expense_detail_paid_by_fkey(id, user(id, username, profile_pic)), expense_member(*, trip_member_info:trip_members(id, user(id, username, profile_pic)))')
        .eq('expense', expenseId)
        .order('created_at', ascending: false);

    return {
      'details': List<Map<String, dynamic>>.from(details),
      'total': total,
    };
  }

  static Future<void> updateSettlementStatus(int memberExpenseId, bool settled) async {
    await _client.from('expense_member').update({'settled': settled}).eq('id', memberExpenseId);
  }

  static Future<void> deleteExpense(int detailId) async {
    // 1. Get the expenseId before deleting
    final detail = await _client
        .from('expense_detail')
        .select('expense')
        .eq('id', detailId)
        .single();
    
    final int expenseId = detail['expense'];

    // 2. Delete the expense detail
    // Due to ON DELETE CASCADE in the database, deleting from expense_detail 
    // should automatically delete from expense_member
    await _client.from('expense_detail').delete().eq('id', detailId);

    // 3. Refresh the total
    await refreshExpenseTotal(expenseId);
  }

  static Future<void> refreshExpenseTotal(int expenseId) async {
    try {
      final response = await _client
          .from('expense_detail')
          .select('amount')
          .eq('expense', expenseId);

      double total = 0;
      for (var row in response) {
        total += (row['amount'] as num).toDouble();
      }

      await _client
          .from('expense')
          .update({'total': total})
          .eq('id', expenseId);
    } catch (e) {
      debugPrint("Error refreshing expense total: $e");
    }
  }

  static Future<List<Map<String, dynamic>>> fetchOverallSpendings() async {
    try {
      final userId = AuthService.currentUserId;
      if (userId == null) return [];

      // Query all trips the user is a member of to get total participation spendings
      final response = await _client
          .from('trip_members')
          .select('id, trip(id, title, expense(expense_detail(expense_member(amount_pay, trip_member))))')
          .eq('user', userId);

      List<Map<String, dynamic>> results = [];
      for (var memberRow in response) {
        final trip = memberRow['trip'];
        if (trip == null) continue;
        
        final userMemberId = memberRow['id'];
        double total = 0;
        
        final expenses = trip['expense'] as List?;
        if (expenses != null) {
          for (var exp in expenses) {
            final details = exp['expense_detail'] as List?;
            if (details != null) {
              for (var detail in details) {
                final members = detail['expense_member'] as List?;
                if (members != null) {
                  for (var member in members) {
                    // Only sum the current user's share
                    if (member['trip_member'] == userMemberId) {
                      total += (member['amount_pay'] as num).toDouble();
                    }
                  }
                }
              }
            }
          }
        }
        if (total > 0) {
          results.add({
            'label': trip['title'],
            'amount': total,
          });
        }
      }
      return results;
    } catch (e) {
      debugPrint("Error fetching overall spendings: $e");
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> fetchTripSpendingsByCategory(int tripId) async {
    try {
      final userId = AuthService.currentUserId;
      if (userId == null) return [];

      // Find the user's trip_member ID for this specific trip
      final memberResponse = await _client
          .from('trip_members')
          .select('id')
          .eq('trip', tripId)
          .eq('user', userId)
          .maybeSingle();
      
      if (memberResponse == null) return [];
      final userMemberId = memberResponse['id'];

      final response = await _client
          .from('expense')
          .select('expense_detail(paid_for, expense_member(amount_pay, trip_member))')
          .eq('trip', tripId);

      Map<String, double> categories = {};
      if (response.isNotEmpty) {
        final details = response[0]['expense_detail'] as List?;
        if (details != null) {
          for (var detail in details) {
            String category = detail['paid_for'] ?? 'Others';
            double amount = 0;
            final members = detail['expense_member'] as List?;
            if (members != null) {
              for (var member in members) {
                // Only sum the current user's share
                if (member['trip_member'] == userMemberId) {
                  amount += (member['amount_pay'] as num).toDouble();
                }
              }
            }
            if (amount > 0) {
              categories[category] = (categories[category] ?? 0) + amount;
            }
          }
        }
      }

      return categories.entries.map((e) => {'label': e.key, 'amount': e.value}).toList();
    } catch (e) {
      debugPrint("Error fetching trip spendings by category: $e");
      return [];
    }
  }
}
