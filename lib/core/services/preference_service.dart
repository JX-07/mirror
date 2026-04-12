import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:kakitravel/core/services/supabase_service.dart';
import 'package:kakitravel/core/services/auth_service.dart';

class PreferenceService {
  final SupabaseClient _client = SupabaseService.client;

  // Get User Preference
  Future<Map<String, dynamic>?> getUserPreference() async {
    final userId = AuthService.currentUserId;
    if (userId == null) return null;

    final response = await _client
        .from('user_preference')
        .select()
        .eq('user', userId)
        .maybeSingle();

    if (response == null) {
      // Create a default preference if it doesn't exist
      final newPref = await _client.from('user_preference').insert({
        'user': userId,
      }).select().single();
      return newPref;
    }

    return response;
  }

  // Update Party
  Future<void> updateParty(String party) async {
    final userId = AuthService.currentUserId;
    if (userId == null) throw 'User not logged in';

    await _client.from('user_preference').upsert({
      'user': userId,
      'party': party,
    }, onConflict: 'user');
  }

  // Update Budget
  Future<void> updateBudget(String budget) async {
    final userId = AuthService.currentUserId;
    if (userId == null) throw 'User not logged in';

    await _client.from('user_preference').upsert({
      'user': userId,
      'budget': budget,
    }, onConflict: 'user');
  }

  // Get Interests
  Future<List<Map<String, dynamic>>> getAllInterests() async {
    try {
      final response = await _client.from('interests').select();
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error in getAllInterests: $e');
      return [];
    }
  }

  // Get User Interests IDs
  Future<List<int>> getUserInterestIds(int preferenceId) async {
    try {
      final response = await _client
          .from('user_interests')
          .select('interests')
          .eq('preference', preferenceId);
      
      return List<int>.from(response.map((e) => e['interests']));
    } catch (e) {
      print('Error in getUserInterestIds: $e');
      return [];
    }
  }


  // Get User Interests Details (Name/Image)
  Future<List<Map<String, dynamic>>> getUserInterests(int preferenceId) async {
    final response = await _client
        .from('user_interests')
        .select('interests!inner(*)')
        .eq('preference', preferenceId);
    
    return List<Map<String, dynamic>>.from(response.map((e) => e['interests']));
  }

  // Toggle Interest
  Future<void> toggleInterest(int preferenceId, int interestId) async {
    final existing = await _client
        .from('user_interests')
        .select()
        .eq('preference', preferenceId)
        .eq('interests', interestId)
        .maybeSingle();

    if (existing != null) {
      await _client
          .from('user_interests')
          .delete()
          .eq('preference', preferenceId)
          .eq('interests', interestId);
    } else {
      await _client.from('user_interests').insert({
        'preference': preferenceId,
        'interests': interestId,
      });
    }
  }
}
