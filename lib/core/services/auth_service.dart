import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:kakitravel/core/services/supabase_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  final SupabaseClient _client = SupabaseService.client;
  static Map<String, dynamic>? currentUserData;

  static String? get currentUserId => currentUserData?['id']?.toString();

  Future<Map<String, dynamic>> getUserById(dynamic id) async {
    return await _client.from('user').select().eq('id', id).single();
  }

  // Check if user session exists in local storage
  Future<Map<String, dynamic>?> checkSession() async {
    final prefs = await SharedPreferences.getInstance();
    final int? userId = prefs.getInt('logged_in_user_id');

    if (userId != null) {
      try {
        final userData = await getUserById(userId);
        currentUserData = userData;
        return userData;
      } catch (e) {
        // If user not found in DB or error, clear local session
        await prefs.remove('logged_in_user_id');
      }
    }
    return null;
  }

  // Log Out
  Future<void> logOut() async {
    currentUserData = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('logged_in_user_id');
  }

  Future<Map<String, dynamic>?> tableLogin({
    required String email,
    required String password,
  }) async {
    // 1. Check if email exists
    final response = await _client
        .from('user')
        .select()
        .eq('email', email)
        .maybeSingle();

    if (response == null) {
      throw 'email not found';
    }

    // 2. Check if password matches
    if (response['password'] != password) {
      throw 'password wrong';
    }

    // 3. Save to SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('logged_in_user_id', response['id'] as int);

    currentUserData = response;
    return response;
  }

  //user create account
  Future<void> tableSignUp({
    required String email,
    required String username,
    required String password,
  }) async {
    // 1. Check if email already exists
    final existingUser = await _client
        .from('user')
        .select()
        .eq('email', email)
        .maybeSingle();

    if (existingUser != null) {
      throw 'Email already registered';
    }

    // 2. Insert new user (is_admin defaults to false in DB usually, but let's be safe)
    final newUser = await _client.from('user').insert({
      'email': email,
      'username': username,
      'password': password,
      'is_admin': false,
    }).select().single();

    // Save to SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('logged_in_user_id', newUser['id'] as int);

    currentUserData = newUser;
  }

  // Update Profile
  Future<void> updateProfileTable({
    required String email,
    required String username,
    String? fullName,
    String? country,
    String? phoneNumber,
    File? imageFile,
  }) async {
    final userId = currentUserData?['id'];
    if (userId == null) throw 'User session not found';

    String? imageUrl = currentUserData?['profile_pic'];

    if (imageFile != null) {
      final fileExt = imageFile.path.split('.').last;
      final filePath = 'profiles/$userId.$fileExt';

      await _client.storage.from('KakiTravel').upload(
        filePath,
        imageFile,
        fileOptions: const FileOptions(upsert: true),
      );

      imageUrl = _client.storage.from('KakiTravel').getPublicUrl(filePath);
      imageUrl = '$imageUrl?t=${DateTime.now().millisecondsSinceEpoch}';
    }

    final updatedUser = await _client
        .from('user')
        .update({
      'email': email,
      'username': username,
      'name': fullName,      
      'country': country,
      'phone_no': phoneNumber, 
      'profile_pic': imageUrl, 
    })
        .eq('id', userId)
        .select()
        .single();

    currentUserData = updatedUser;
  }

  Future<void> updateOnlyPassword(String newPassword) async {
    final userId = currentUserData?['id'];
    if (userId == null) throw 'User session not found';

    await _client
        .from('user')
        .update({'password': newPassword})
        .eq('id', userId);
  }

  Future<void> deleteAccount() async {
    final userId = currentUserData?['id'];
    if (userId == null) throw 'User session not found';

    // 1. Delete from database
    await _client.from('user').delete().eq('id', userId);

    // 2. Clear local session
    await logOut();
  }
}
